local M = {}

local project = require("utils.project")
local store_cache

local function store_path()
	return vim.fs.joinpath(vim.fn.stdpath("state"), "editor-pins.json")
end

local function normalize(path)
	if not path or path == "" then
		return ""
	end
	return vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
end

local function load_store()
	if store_cache then
		return store_cache
	end
	local fd = vim.uv.fs_open(store_path(), "r", 438)
	if fd then
		local stat = vim.uv.fs_fstat(fd)
		local raw = stat and stat.size > 0 and vim.uv.fs_read(fd, stat.size, 0) or nil
		vim.uv.fs_close(fd)
		if raw then
			local ok, decoded = pcall(vim.json.decode, raw)
			if ok and type(decoded) == "table" then
				store_cache = decoded
				return store_cache
			end
		end
	end
	store_cache = {}
	return store_cache
end

local function save_store()
	local path = store_path()
	vim.fn.mkdir(vim.fs.dirname(path), "p")
	local ok, encoded = pcall(vim.json.encode, store_cache or {})
	if not ok then
		return
	end
	local fd = vim.uv.fs_open(path, "w", 438)
	if fd then
		vim.uv.fs_write(fd, encoded)
		vim.uv.fs_close(fd)
	end
end

local function list_for(root)
	local key = normalize(root or project.root())
	local store = load_store()
	if type(store[key]) ~= "table" then
		store[key] = {}
	end
	return store[key], key
end

function M.toggle(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	if vim.bo[buf].buftype ~= "" then
		vim.notify("Only normal files can be pinned", vim.log.levels.WARN, { title = "Pins" })
		return
	end
	local path = normalize(vim.api.nvim_buf_get_name(buf))
	if path == "" then
		vim.notify("Save the file before pinning", vim.log.levels.WARN, { title = "Pins" })
		return
	end
	local root = project.buffer_root(buf)
	local items = list_for(root)
	for i, item in ipairs(items) do
		if item == path then
			table.remove(items, i)
			save_store()
			vim.notify("Unpinned " .. vim.fs.basename(path), vim.log.levels.INFO, { title = "Pins" })
			return
		end
	end
	items[#items + 1] = path
	save_store()
	vim.notify(string.format("Pinned [%d] %s", #items, vim.fs.basename(path)), vim.log.levels.INFO, { title = "Pins" })
end

function M.jump(index)
	local items = list_for()
	local target = items[index]
	if not target then
		vim.notify("No pinned file at slot " .. index, vim.log.levels.INFO, { title = "Pins" })
		return
	end
	vim.cmd.edit(vim.fn.fnameescape(target))
end

function M.select()
	local root = project.root()
	local items = list_for(root)
	if #items == 0 then
		vim.notify("No pinned files in this project (use <leader>pa to pin)", vim.log.levels.INFO, { title = "Pins" })
		return
	end
	local labels = {}
	for i, path in ipairs(items) do
		local rel = vim.fs.relpath(root, path) or path
		labels[i] = string.format("[%d] %s", i, rel)
	end
	vim.ui.select(labels, { prompt = "Pinned Files (" .. vim.fs.basename(root) .. ")" }, function(_, idx)
		if idx then
			M.jump(idx)
		end
	end)
end

function M.clear()
	local items = list_for()
	for i = #items, 1, -1 do
		items[i] = nil
	end
	save_store()
	vim.notify("Cleared project pins", vim.log.levels.INFO, { title = "Pins" })
end

return M
