local function augroup(name)
	return vim.api.nvim_create_augroup("lazyvim_" .. name, { clear = true })
end

-- 各语言内置 indent/ftplugin 脚本会在 FileType 时：
-- 1) 向 indentkeys/cinkeys 重新附加 `:` / `<:>`（导致输入冒号自动左移缩进）
-- 2) 用 `noremap <buffer>` 定义 `[[` / `[]` / `]]` / `][` 等跳转（意外污染 Select 模式 `s`，
--    导致补全函数选中参数占位符如 `make(t Type, ...)` 时无法直接输入 `[` 或 `]`）
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("clean_indent_and_select_maps"),
	callback = function(args)
		vim.opt_local.indentkeys:remove({ ":", "<:>" })
		vim.opt_local.cinkeys:remove({ ":", "<:>" })

		for _, m in ipairs(vim.api.nvim_buf_get_keymap(args.buf, "s")) do
			local lhs = m.lhs or ""
			-- 保留 `<Tab>` / `<S-Tab>` / `<C-...>` / `<Plug>` 等特殊键，移除普通可打印字符前缀的 Select 映射
			if lhs ~= "" and not lhs:match("^<") then
				pcall(vim.keymap.del, "s", lhs, { buffer = args.buf })
			end
		end
	end,
})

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

-- 光标所在行的诊断信息：在虚拟行最左侧从头完整换行显示，不被右侧截断
local diag_ns = vim.api.nvim_create_namespace("cursor_line_diagnostics")
local diag_hl = {
	[vim.diagnostic.severity.ERROR] = "DiagnosticVirtualTextError",
	[vim.diagnostic.severity.WARN] = "DiagnosticVirtualTextWarn",
	[vim.diagnostic.severity.INFO] = "DiagnosticVirtualTextInfo",
	[vim.diagnostic.severity.HINT] = "DiagnosticVirtualTextHint",
}
local diag_icon = {
	[vim.diagnostic.severity.ERROR] = " ",
	[vim.diagnostic.severity.WARN] = " ",
	[vim.diagnostic.severity.INFO] = " ",
	[vim.diagnostic.severity.HINT] = " ",
}

local function wrap_line(text, width)
	local out = {}
	while vim.fn.strdisplaywidth(text) > width do
		local cut = vim.fn.strcharpart(text, 0, width)
		local space = cut:match("^(.*)%s+%S*$")
		if space and #space > math.floor(width * 0.4) then
			cut = space
		end
		table.insert(out, cut)
		text = vim.trim(text:sub(#cut + 1))
	end
	if text ~= "" or #out == 0 then
		table.insert(out, text)
	end
	return out
end

local function render_cursor_diagnostics(buf)
	if not vim.api.nvim_buf_is_valid(buf) then
		return
	end
	vim.api.nvim_buf_clear_namespace(buf, diag_ns, 0, -1)
	if vim.api.nvim_get_current_buf() ~= buf then
		return
	end
	local lnum = vim.api.nvim_win_get_cursor(0)[1] - 1
	local diags = vim.diagnostic.get(buf, { lnum = lnum })
	if #diags == 0 then
		return
	end
	local win_w = math.max(30, vim.api.nvim_win_get_width(0) - 8)
	local virt_lines = {}
	for _, d in ipairs(diags) do
		local hl = diag_hl[d.severity] or "DiagnosticVirtualTextInfo"
		local icon = diag_icon[d.severity] or "● "
		local first = true
		for raw_line in (d.message .. "\n"):gmatch("(.-)\n") do
			for _, chunk in ipairs(wrap_line(raw_line, win_w)) do
				local prefix = first and (" " .. icon) or "    "
				first = false
				table.insert(virt_lines, { { prefix .. chunk, hl } })
			end
		end
	end
	if #virt_lines > 0 then
		vim.api.nvim_buf_set_extmark(buf, diag_ns, lnum, 0, {
			virt_lines = virt_lines,
			virt_lines_above = false,
		})
	end
end

vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "DiagnosticChanged", "BufEnter" }, {
	group = augroup("cursor_line_diagnostics"),
	callback = function(args)
		render_cursor_diagnostics(args.buf)
	end,
})
