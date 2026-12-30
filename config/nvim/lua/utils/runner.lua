local M = {}

local project = require("utils.project")
local last_by_root = {}

local function quote(path)
	return vim.fn.shellescape(path)
end

local function add_unique(tasks, seen, label, cmd, cwd)
	local key = (cwd or "") .. "\0" .. cmd
	if seen[key] then
		return
	end
	seen[key] = true
	tasks[#tasks + 1] = { label = label, cmd = cmd, cwd = cwd }
end

local function file_runner(buf, root)
	if not buf or not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
		return nil
	end
	local path = vim.api.nvim_buf_get_name(buf)
	if path == "" or not vim.uv.fs_stat(path) then
		return nil
	end
	local ft = vim.bo[buf].filetype
	local rel = vim.fs.relpath(root, path) or vim.fs.basename(path)
	local target = quote(rel)

	if ft == "python" then
		return "Run file: " .. rel, "python3 " .. target
	elseif ft == "fish" then
		return "Run script: " .. rel, "fish " .. target
	elseif ft == "sh" or ft == "bash" then
		return "Run script: " .. rel, "bash " .. target
	elseif ft == "lua" then
		local runner = vim.fn.executable("lua") == 1 and "lua " or "nvim -l "
		return "Run Lua: " .. rel, runner .. target
	elseif ft == "javascript" or ft == "javascriptreact" then
		local runner = vim.fn.executable("bun") == 1 and "bun run " or "node "
		return "Run JS: " .. rel, runner .. target
	elseif ft == "typescript" or ft == "typescriptreact" then
		if vim.fn.executable("bun") == 1 then
			return "Run TS (bun): " .. rel, "bun run " .. target
		elseif vim.fn.executable("tsx") == 1 then
			return "Run TS (tsx): " .. rel, "tsx " .. target
		end
	elseif ft == "go" then
		return "Run Go: " .. rel, "go run " .. target
	elseif ft == "rust" then
		local bin = rel:match("^src/bin/([^/]+)%.rs$")
		if bin and vim.uv.fs_stat(vim.fs.joinpath(root, "Cargo.toml")) then
			return "Cargo run bin: " .. bin, "cargo run --quiet --bin " .. bin
		end
		local example = rel:match("^examples/([^/]+)%.rs$")
		if example and vim.uv.fs_stat(vim.fs.joinpath(root, "Cargo.toml")) then
			return "Cargo example: " .. example, "cargo run --example " .. example
		end
		if not vim.uv.fs_stat(vim.fs.joinpath(root, "Cargo.toml")) then
			return "Compile & run: " .. rel, ("rustc %s -o /tmp/nvim_rust_run && /tmp/nvim_rust_run"):format(target)
		end
	end
	return nil
end

local function detect_pkg_mgr(root)
	if vim.uv.fs_stat(vim.fs.joinpath(root, "bun.lock")) or vim.uv.fs_stat(vim.fs.joinpath(root, "bun.lockb")) then
		return "bun"
	elseif vim.uv.fs_stat(vim.fs.joinpath(root, "pnpm-lock.yaml")) then
		return "pnpm"
	elseif vim.uv.fs_stat(vim.fs.joinpath(root, "yarn.lock")) then
		return "yarn"
	end
	return "npm"
end

function M.discover(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	local root = project.buffer_root(buf)
	local tasks, seen = {}, {}

	local last = last_by_root[root]
	if last then
		add_unique(tasks, seen, "Last: " .. last.cmd, last.cmd, last.cwd or root)
	end

	local flabel, fcmd = file_runner(buf, root)
	if flabel and fcmd then
		add_unique(tasks, seen, flabel, fcmd, root)
	end

	if vim.uv.fs_stat(vim.fs.joinpath(root, "Cargo.toml")) then
		add_unique(tasks, seen, "Cargo run", "cargo run", root)
		add_unique(tasks, seen, "Cargo test", "cargo test", root)
		add_unique(tasks, seen, "Cargo clippy", "cargo clippy --no-deps", root)
	end

	if vim.uv.fs_stat(vim.fs.joinpath(root, "go.mod")) then
		add_unique(tasks, seen, "Go test ./...", "go test ./...", root)
		add_unique(tasks, seen, "Go run .", "go run .", root)
	end

	local pkg_path = vim.fs.joinpath(root, "package.json")
	if vim.uv.fs_stat(pkg_path) then
		local ok_read, lines = pcall(vim.fn.readfile, pkg_path)
		if ok_read then
			local ok_json, decoded = pcall(vim.json.decode, table.concat(lines, "\n"))
			if ok_json and type(decoded) == "table" and type(decoded.scripts) == "table" then
				local pm = detect_pkg_mgr(root)
				local names = vim.tbl_keys(decoded.scripts)
				table.sort(names)
				for _, name in ipairs(names) do
					add_unique(tasks, seen, pm .. " run " .. name, pm .. " run " .. name, root)
				end
			end
		end
	end

	return tasks, root
end

function M.run_task(task)
	local cwd = task.cwd or project.root()
	last_by_root[cwd] = task
	local term = Snacks.terminal.open(nil, {
		cwd = cwd,
		win = { position = "right", width = 0.45 },
		auto_insert = false,
	})
	if term and term.buf then
		vim.defer_fn(function()
			local job_id = vim.b[term.buf] and vim.b[term.buf].terminal_job_id
			if job_id then
				vim.fn.chansend(job_id, task.cmd .. "\n")
			end
		end, 80)
	end
end

function M.select()
	local tasks, root = M.discover()
	if #tasks == 0 then
		vim.notify("No runnable tasks found for " .. vim.fs.basename(root), vim.log.levels.INFO, { title = "Runner" })
		return
	end
	vim.ui.select(tasks, {
		prompt = "Run Task (" .. vim.fs.basename(root) .. ")",
		format_item = function(item)
			return item.label
		end,
	}, function(choice)
		if choice then
			M.run_task(choice)
		end
	end)
end

function M.run_last()
	local root = project.root()
	local last = last_by_root[root]
	if last then
		M.run_task(last)
	else
		M.select()
	end
end

M.run = M.select
M.rerun = M.run_last

return M
