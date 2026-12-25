local function augroup(name)
	return vim.api.nvim_create_augroup("user_" .. name, { clear = true })
end

-- 1. 清理语言内置 ftplugin 附加的冒号回退缩进，以及污染 Select 模式的可打印字符映射
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("clean_indent_and_select_maps"),
	callback = function(args)
		vim.opt_local.indentkeys:remove({ ":", "<:>" })
		vim.opt_local.cinkeys:remove({ ":", "<:>" })

		for _, m in ipairs(vim.api.nvim_buf_get_keymap(args.buf, "s")) do
			local lhs = m.lhs or ""
			if lhs ~= "" and not lhs:match("^<") then
				pcall(vim.keymap.del, "s", lhs, { buffer = args.buf })
			end
		end
	end,
})

-- 2. LSP Inlay Hints：默认开启（<leader>uh 可切换），进入 Insert 模式时暂停避免列越界
vim.api.nvim_create_autocmd("LspAttach", {
	group = augroup("inlay_hint_default"),
	callback = function(args)
		local client = vim.lsp.get_client_by_id(args.data.client_id)
		if not (client and client:supports_method("textDocument/inlayHint")) then
			return
		end
		if vim.bo[args.buf].filetype == "vue" then
			return
		end
		if vim.api.nvim_get_mode().mode:sub(1, 1) == "i" then
			vim.b[args.buf].inlay_hint_was_enabled = true
		else
			vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
		end
	end,
})

vim.api.nvim_create_autocmd("InsertEnter", {
	group = augroup("inlay_hint_insert"),
	callback = function(args)
		if vim.lsp.inlay_hint.is_enabled({ bufnr = args.buf }) then
			vim.b[args.buf].inlay_hint_was_enabled = true
			vim.lsp.inlay_hint.enable(false, { bufnr = args.buf })
		end
	end,
})

vim.api.nvim_create_autocmd("InsertLeave", {
	group = augroup("inlay_hint_insert"),
	callback = function(args)
		if vim.b[args.buf].inlay_hint_was_enabled then
			vim.b[args.buf].inlay_hint_was_enabled = false
			vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
		end
	end,
})

-- 3. 保存前自动格式化（conform.nvim）
vim.api.nvim_create_autocmd("BufWritePre", {
	group = augroup("format_on_save"),
	pattern = "*",
	callback = function(args)
		require("conform").format({ bufnr = args.buf })
	end,
})

-- 4. 辅助/文档类窗口按 q 快速关闭
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("close_with_q"),
	pattern = {
		"PlenaryTestPopup",
		"checkhealth",
		"dbout",
		"gitsigns-blame",
		"grug-far",
		"help",
		"lspinfo",
		"neotest-output",
		"neotest-output-panel",
		"neotest-summary",
		"notify",
		"qf",
		"spectre_panel",
		"startuptime",
		"tsplayground",
	},
	callback = function(event)
		vim.bo[event.buf].buflisted = false
		vim.schedule(function()
			vim.keymap.set("n", "q", function()
				vim.cmd("close")
				pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
			end, { buffer = event.buf, silent = true, desc = "Quit buffer" })
		end)
	end,
})

-- 5. 重新打开文件时自动回到上次光标位置
vim.api.nvim_create_autocmd("BufReadPost", {
	group = augroup("last_loc"),
	callback = function(event)
		local exclude = { gitcommit = true, gitrebase = true, commit = true, jjdescription = true }
		local buf = event.buf
		if vim.bo[buf].buftype ~= "" or exclude[vim.bo[buf].filetype] or vim.b[buf].editor_last_loc then
			return
		end
		vim.b[buf].editor_last_loc = true
		local mark = vim.api.nvim_buf_get_mark(buf, '"')
		local lcount = vim.api.nvim_buf_line_count(buf)
		if mark[1] > 0 and mark[1] <= lcount then
			pcall(vim.api.nvim_win_set_cursor, 0, mark)
		end
	end,
})
