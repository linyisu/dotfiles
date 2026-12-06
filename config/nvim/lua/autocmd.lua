local function augroup(name)
	return vim.api.nvim_create_augroup("lazyvim_" .. name, { clear = true })
end

-- 默认在支持的 LSP 上开启 inlay_hint（可通过 <leader>uh 手动开关）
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

-- 插入模式暂时关闭 inlay_hint，避免输入过程中列号越界触发 Invalid 'col': out of range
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
vim.api.nvim_create_autocmd("BufWritePre", {
	pattern = "*",
	callback = function(args)
		require("conform").format({ bufnr = args.buf })
	end,
})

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
			end, {
				buffer = event.buf,
				silent = true,
				desc = "Quit buffer",
			})
		end)
	end,
})
