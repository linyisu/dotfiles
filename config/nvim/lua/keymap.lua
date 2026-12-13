local map = vim.api.nvim_set_keymap

local opts = { noremap = true, silent = true }

map("t", "<C-]>", "<C-\\><C-n>", opts)
-- 禁用 q：宏录制暂时用不到，同时去掉误触 q: / q/ / q? 弹出的命令行窗口
vim.keymap.set("n", "q", "<Nop>")
map("n", "<C-z>", "", opts)
map("t", "<C-z>", "", opts)

vim.keymap.set("n", "<leader>+", "<C-w>+")
vim.keymap.set("n", "<leader>>", "<C-w>>")
vim.keymap.set("n", "<leader><", "<C-w><")
map("n", "<C-+>", "<C-w>+", {})
map("n", "<leader>ga", ":DiffviewOpen<CR>", { desc = "Open diff view" })
map("n", "<leader>gF", ":DiffviewFileHistory<CR>", { desc = "Diff view file history" })
map("n", "<C-h>", "<C-w>h", { noremap = true, silent = true })
map("n", "<C-l>", "<C-w>l", { noremap = true, silent = true })
map("n", "<C-j>", "<C-w>j", { noremap = true, silent = true })
map("n", "<C-k>", "<C-w>k", { noremap = true, silent = true })

map("i", "<C-r>", "", { noremap = true, silent = true })

map("n", "<leader>cr", ":lua vim.lsp.buf.rename()<CR>", { desc = "Lsp rename" })
map("n", "<leader>ca", ":FzfLua lsp_code_actions<CR>", { desc = "Code action" })
map("n", "gl", ":lua vim.diagnostic.open_float({ border = 'rounded' })<CR>", { desc = "Line Diagnostics" })

-- map("n", "gr", ":FzfLua lsp_references<CR>", { desc = "References" })
-- map("n", "gD", ":FzfLua lsp_declarations<CR>", { desc = "Goto Declaration" })
-- map("n", "gd", ":FzfLua lsp_definitions<CR>", { desc = "Goto Definition" })
-- map("n", "gy", ":lua vim.lsp.buf.type_definition()<CR>", { desc = "Goto T[y]pe Definition" })
-- map("n", "gI", ":FzfLua lsp_implementations<CR>", { desc = "Goto Implementation" })

map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Increase Window Height" })
map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Decrease Window Height" })
map("n", "<C-Left>", "<cmd>vertical resize +2<cr>", { desc = "Increase Window Width" })
map("n", "<C-Right>", "<cmd>vertical resize -2<cr>", { desc = "Decrease Window Width" })

-- 使用 "x"（仅 Visual）而非 "v"（Visual + Select），避免补全占位符选中时输入 `<` / `>` 被拦截
map("x", "<", "<gv", opts)
map("x", ">", ">gv", opts)

map("n", "<leader>l", "<cmd>Lazy<cr>", { desc = "Lazy" })

-- 右侧分屏终端与非阻塞命令运行（打开交互式 Shell 并发送首条命令，跑完可继续在里面输入）
vim.api.nvim_create_user_command("Run", function(cmd_opts)
	local term = Snacks.terminal.open(nil, {
		win = { position = "right", width = 0.45 },
		auto_insert = false,
	})
	if term and term.buf then
		vim.defer_fn(function()
			local job_id = vim.b[term.buf] and vim.b[term.buf].terminal_job_id
			if job_id then
				vim.fn.chansend(job_id, cmd_opts.args .. "\n")
			end
		end, 80)
	end
end, { nargs = "+", complete = "shellcmd" })

-- 后台静默单次运行命令（不开分屏、不阻塞画面，结束后通过通知反馈结果）
vim.api.nvim_create_user_command("Bg", function(cmd_opts)
	local cmd = cmd_opts.args
	Snacks.notify.info("Running in background: `" .. cmd .. "`", { title = "Bg" })
	vim.system({ "sh", "-c", cmd }, { text = true }, function(res)
		vim.schedule(function()
			local out = vim.trim((res.stdout or "") .. "\n" .. (res.stderr or ""))
			if res.code == 0 then
				local msg = out ~= "" and out or ("`" .. cmd .. "` finished (exit 0)")
				Snacks.notify.info(msg, { title = "Bg Done" })
			else
				local msg = out ~= "" and out or ("`" .. cmd .. "` exited with code " .. res.code)
				Snacks.notify.error(msg, { title = "Bg Failed (" .. res.code .. ")" })
			end
			vim.cmd.checktime()
		end)
	end)
end, { nargs = "+", complete = "shellcmd" })

vim.keymap.set("n", "<leader>!", ":Bg ", { desc = "Run command in background" })
-- 让 :! 自动转为 :Run 在右侧终端执行（不影响 :q! 或 :'<,'>! 等用法）
vim.cmd([[cnoreabbrev <expr> ! (getcmdtype() == ':' && getcmdline() == '!') ? 'Run' : '!']])
vim.keymap.set("c", "<CR>", function()
	if vim.fn.getcmdtype() == ":" then
		local args = vim.fn.getcmdline():match("^!%s*(.+)$")
		if args then
			return "<C-u>Run " .. args .. "<CR>"
		end
	end
	return "<CR>"
end, { expr = true, desc = "Run :! in side terminal" })
vim.keymap.set("n", "<leader>tt", function()
	Snacks.terminal.toggle(nil, {
		win = { position = "right", width = 0.45 },
		auto_insert = false,
	})
end, { desc = "Toggle right terminal" })
