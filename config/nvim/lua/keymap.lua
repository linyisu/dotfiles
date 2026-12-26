local map = vim.keymap.set
local silent = { silent = true }

-- =============================================================================
-- 基础按键
-- =============================================================================
map("t", "<C-]>", "<C-\\><C-n>", silent)
map("n", "<Esc>", "<cmd>nohlsearch<cr>", silent)
map("n", "q", "<Nop>") -- 禁用宏录制，避免误触 q: / q/ / q?
map({ "n", "t" }, "<C-z>", "<Nop>", silent)
map("i", "<C-r>", "<Nop>", silent)
map("n", "<leader>l", "<cmd>Lazy<cr>", { desc = "插件管理 (Lazy)" })

-- Visual 模式连续缩进（使用 "x" 避免干扰 Select 模式补全占位符）
map("x", "<", "<gv", silent)
map("x", ">", ">gv", silent)

-- =============================================================================
-- 窗口焦点切换 & 智能方向缩放
-- =============================================================================
map("n", "<C-h>", "<C-w>h", silent)
map("n", "<C-j>", "<C-w>j", silent)
map("n", "<C-k>", "<C-w>k", silent)
map("n", "<C-l>", "<C-w>l", silent)

-- 无论光标在左/右或上/下窗口，Ctrl+方向键始终按视觉方向推动分割线
local function smart_resize(dir, step)
	step = step or 2
	if dir == "left" or dir == "right" then
		local has_right = vim.fn.winnr() ~= vim.fn.winnr("l")
		local grow = (dir == "right") == has_right
		vim.cmd("vertical resize " .. (grow and "+" or "-") .. step)
	else
		local has_below = vim.fn.winnr() ~= vim.fn.winnr("j")
		local grow = (dir == "down") == has_below
		vim.cmd("resize " .. (grow and "+" or "-") .. step)
	end
end

map("n", "<C-Up>", function() smart_resize("up", 2) end, { desc = "窗口边界上移" })
map("n", "<C-Down>", function() smart_resize("down", 2) end, { desc = "窗口边界下移" })
map("n", "<C-Left>", function() smart_resize("left", 2) end, { desc = "窗口边界左移" })
map("n", "<C-Right>", function() smart_resize("right", 2) end, { desc = "窗口边界右移" })

-- =============================================================================
-- LSP 与诊断
-- =============================================================================
map("n", "<leader>cr", vim.lsp.buf.rename, { desc = "LSP 重命名符号" })
map("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "代码操作 (Action)" })
map("n", "gl", function()
	vim.diagnostic.open_float({ border = "rounded" })
end, { desc = "当前行诊断详情" })

-- =============================================================================
-- 侧边终端 & 任务运行（:Run / :Bg / :! / <leader>tt / <leader>R）
-- =============================================================================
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

vim.api.nvim_create_user_command("Bg", function(cmd_opts)
	local cmd = cmd_opts.args
	Snacks.notify.info("Running in background: `" .. cmd .. "`", { title = "Bg" })
	vim.system({ "sh", "-c", cmd }, { text = true }, function(res)
		vim.schedule(function()
			local out = vim.trim((res.stdout or "") .. "\n" .. (res.stderr or ""))
			if res.code == 0 then
				Snacks.notify.info(out ~= "" and out or ("`" .. cmd .. "` finished (exit 0)"), { title = "Bg Done" })
			else
				Snacks.notify.error(
					out ~= "" and out or ("`" .. cmd .. "` exited with code " .. res.code),
					{ title = "Bg Failed (" .. res.code .. ")" }
				)
			end
			vim.cmd.checktime()
		end)
	end)
end, { nargs = "+", complete = "shellcmd" })

-- 让 :! 自动转为 :Run 在右侧终端非阻塞执行（不影响 :q! 等命令）
vim.cmd([[cnoreabbrev <expr> ! (getcmdtype() == ':' && getcmdline() == '!') ? 'Run' : '!']])
map("c", "<CR>", function()
	if vim.fn.getcmdtype() == ":" then
		local args = vim.fn.getcmdline():match("^!%s*(.+)$")
		if args then
			return "<C-u>Run " .. args .. "<CR>"
		end
	end
	return "<CR>"
end, { expr = true, desc = "Run :! in side terminal" })

map("n", "<leader>!", ":Bg ", { desc = "后台运行命令" })
map("n", "<leader>tt", function()
	Snacks.terminal.toggle(nil, {
		win = { position = "right", width = 0.45 },
		auto_insert = false,
	})
end, { desc = "开关右侧终端" })
map("n", "<leader>R", function() require("utils.runner").run() end, { desc = "运行项目/文件任务" })
map("n", "<leader>rl", function() require("utils.runner").rerun() end, { desc = "重新运行上次任务" })

-- =============================================================================
-- 项目置顶文件（Pins）与会话管理（Session）
-- =============================================================================
map("n", "<leader>pa", function() require("utils.pins").toggle() end, { desc = "置顶/取消当前文件" })
map("n", "<leader>pp", function() require("utils.pins").select() end, { desc = "选择置顶文件" })
map("n", "<leader>pc", function() require("utils.pins").clear() end, { desc = "清空项目置顶" })
for i = 1, 5 do
	map("n", "<leader>" .. i, function()
		require("utils.pins").jump(i)
	end, { desc = "跳到置顶文件 " .. i })
end

map("n", "<leader>qs", function() require("utils.session").restore() end, { desc = "恢复项目会话" })
map("n", "<leader>qS", function() require("utils.session").select() end, { desc = "选择历史会话" })
map("n", "<leader>qd", function() require("utils.session").disable() end, { desc = "退出时不保存会话" })
