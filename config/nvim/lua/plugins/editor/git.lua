local codediff_numhl_ns = vim.api.nvim_create_namespace("codediff_sync_numhl")
local codediff_tab_bufs = {}
local ts_ctx_suspended_by_codediff = false

local function sync_codediff_ts_context()
	local ok_lc, lc = pcall(require, "codediff.ui.lifecycle")
	local in_codediff = ok_lc and lc.get_session(vim.api.nvim_get_current_tabpage()) ~= nil
	local ts_ctx = package.loaded["treesitter-context"]
	if not ts_ctx then
		return
	end
	if in_codediff then
		if ts_ctx.enabled() then
			ts_ctx_suspended_by_codediff = true
			ts_ctx.disable()
		end
	elseif ts_ctx_suspended_by_codediff then
		ts_ctx_suspended_by_codediff = false
		if not ts_ctx.enabled() then
			ts_ctx.enable()
		end
	end
end

local gitsigns_nr_suppress_pairs = {
	"GitSignsAddNr:LineNr",
	"GitSignsChangeNr:LineNr",
	"GitSignsDeleteNr:LineNr",
	"GitSignsTopdeleteNr:LineNr",
	"GitSignsChangedeleteNr:LineNr",
	"GitSignsUntrackedNr:LineNr",
	"GitSignsStagedAddNr:LineNr",
	"GitSignsStagedChangeNr:LineNr",
	"GitSignsStagedDeleteNr:LineNr",
	"GitSignsStagedTopdeleteNr:LineNr",
	"GitSignsStagedChangedeleteNr:LineNr",
}

local function suppress_gitsigns_numhl_in_win(win)
	if not win or not vim.api.nvim_win_is_valid(win) then
		return
	end
	local cur = vim.wo[win].winhighlight or ""
	local parts = {}
	local seen = {}
	for entry in cur:gmatch("[^,]+") do
		local key = entry:match("^([^:]+):")
		if key then
			seen[key] = true
		end
		parts[#parts + 1] = entry
	end
	local changed = false
	for _, pair in ipairs(gitsigns_nr_suppress_pairs) do
		local key = pair:match("^([^:]+):")
		if not seen[key] then
			parts[#parts + 1] = pair
			changed = true
		end
	end
	if changed then
		vim.wo[win].winhighlight = table.concat(parts, ",")
	end
end

local function clear_tab_numhl(tabpage)
	local bufs = codediff_tab_bufs[tabpage]
	if not bufs then
		return
	end
	for bufnr in pairs(bufs) do
		if vim.api.nvim_buf_is_valid(bufnr) then
			vim.api.nvim_buf_clear_namespace(bufnr, codediff_numhl_ns, 0, -1)
		end
	end
	codediff_tab_bufs[tabpage] = nil
end

local function apply_codediff_range_numhl(bufnr, range, hl_group)
	if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) or not range or range.end_line <= range.start_line then
		return
	end
	local line_count = vim.api.nvim_buf_line_count(bufnr)
	local start_row = math.max(range.start_line - 1, 0)
	local end_row = math.min(range.end_line - 1, line_count)
	if end_row <= start_row then
		return
	end
	pcall(vim.api.nvim_buf_set_extmark, bufnr, codediff_numhl_ns, start_row, 0, {
		end_row = end_row - 1,
		end_col = 0,
		number_hl_group = hl_group,
		priority = 100,
		strict = false,
	})
end

local function sync_codediff_numhl(tabpage)
	if not tabpage or not vim.api.nvim_tabpage_is_valid(tabpage) then
		return
	end
	local ok, session_api = pcall(require, "codediff.api.session")
	if not ok then
		return
	end
	local sess = session_api.get_session(tabpage)
	clear_tab_numhl(tabpage)
	if not sess then
		return
	end

	-- 屏蔽 CodeDiff 窗口里 gitsigns 的行号染色（仅作用于当前窗口，不影响普通编辑页）
	if sess.original then
		suppress_gitsigns_numhl_in_win(sess.original.winid)
	end
	if sess.modified then
		suppress_gitsigns_numhl_in_win(sess.modified.winid)
	end
	if sess.result then
		suppress_gitsigns_numhl_in_win(sess.result.winid)
	end

	-- 用 CodeDiff 自身的 diff 区间渲染行号颜色，保证与内容区高亮口径完全一致
	local tracked = {}
	local orig_buf = sess.layout ~= "inline" and sess.original and sess.original.bufnr or nil
	local mod_buf = sess.modified and sess.modified.bufnr or nil
	if orig_buf and vim.api.nvim_buf_is_valid(orig_buf) then
		tracked[orig_buf] = true
		vim.api.nvim_buf_clear_namespace(orig_buf, codediff_numhl_ns, 0, -1)
	end
	if mod_buf and vim.api.nvim_buf_is_valid(mod_buf) then
		tracked[mod_buf] = true
		vim.api.nvim_buf_clear_namespace(mod_buf, codediff_numhl_ns, 0, -1)
	end
	codediff_tab_bufs[tabpage] = tracked

	for _, change in ipairs(sess.changes or {}) do
		if orig_buf then
			apply_codediff_range_numhl(orig_buf, change.original, "CodeDiffDeleteNr")
		end
		if mod_buf then
			apply_codediff_range_numhl(mod_buf, change.modified, "CodeDiffAddNr")
		end
	end
end

local function toggle_codediff(panel_name, cmd)
	local ok, lc = pcall(require, "codediff.ui.lifecycle")
	if ok then
		local cur = vim.api.nvim_get_current_tabpage()
		local cur_sess = lc.get_session(cur)
		if cur_sess then
			local same = cur_sess.panel and cur_sess.panel.name == panel_name
			lc.close(cur)
			if same then
				return
			end
		else
			for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
				local sess = lc.get_session(tab)
				if sess and sess.panel and sess.panel.name == panel_name then
					vim.api.nvim_set_current_tabpage(tab)
					return
				end
			end
		end
	end
	vim.cmd(cmd)
end

return {
	{
		"linyisu/jj-bond.nvim",
		cmd = "JJBond",
		keys = {
			{ "<leader>jb", "<cmd>JJBond<cr>", desc = "Open jj-bond" },
		},
		opts = {},
	},
	{
		-- VS Code 风格双层（行级 + 字符级）代码审查工具，支持 Git 与 Jujutsu
		"esmuellert/codediff.nvim",
		dependencies = { "MunifTanjim/nui.nvim" },
		cmd = "CodeDiff",
		keys = {
			{ "<leader>ga", function() toggle_codediff("explorer", "CodeDiff") end, desc = "Toggle Diff Review (CodeDiff)" },
			{ "<leader>gh", function() toggle_codediff("history", "CodeDiff history") end, desc = "Toggle Commit History (CodeDiff)" },
		},
		opts = {
			explorer = {
				width = 32,
				view_mode = "tree",
				auto_open_on_cursor = true,
			},
			keymaps = {
				view = {
					next_file = "<Tab>",
					prev_file = "<S-Tab>",
					close_on_open_in_prev_tab = true, -- 按 gf 跳回原编辑页时顺便关闭审查层
				},
			},
		},
		config = function(_, opts)
			vim.api.nvim_set_hl(0, "CodeDiffAddNr", { link = "DiagnosticOk", default = true })
			vim.api.nvim_set_hl(0, "CodeDiffDeleteNr", { link = "DiagnosticError", default = true })

			require("codediff").setup(opts)

			local group = vim.api.nvim_create_augroup("CodeDiffSyncNumberHl", { clear = true })
			vim.api.nvim_create_autocmd("User", {
				group = group,
				pattern = { "CodeDiffOpen", "CodeDiffRender" },
				callback = function(ev)
					local tabpage = ev.data and ev.data.tabpage or vim.api.nvim_get_current_tabpage()
					sync_codediff_numhl(tabpage)
					sync_codediff_ts_context()
				end,
			})
			vim.api.nvim_create_autocmd("User", {
				group = group,
				pattern = "CodeDiffClose",
				callback = function(ev)
					local tabpage = ev.data and ev.data.tabpage or vim.api.nvim_get_current_tabpage()
					clear_tab_numhl(tabpage)
					vim.schedule(sync_codediff_ts_context)
				end,
			})
			vim.api.nvim_create_autocmd("TabEnter", {
				group = group,
				callback = sync_codediff_ts_context,
			})
		end,
	},
	{
		"lewis6991/gitsigns.nvim",
		config = function()
			require("gitsigns").setup({
				signs = {
					add = { text = "┃" },
					change = { text = "┃" },
					delete = { text = "_" },
					topdelete = { text = "‾" },
					changedelete = { text = "~" },
					untracked = { text = "┆" },
				},
				signs_staged = {
					add = { text = "┃" },
					change = { text = "┃" },
					delete = { text = "_" },
					topdelete = { text = "‾" },
					changedelete = { text = "~" },
					untracked = { text = "┆" },
				},
				signs_staged_enable = true,
				signcolumn = false, -- 去掉行旁竖条，改用行号染色
				numhl = true, -- 通过行号柔和染色指示 Git 新增/修改/删除
				linehl = false, -- Toggle with `:Gitsigns toggle_linehl`
				word_diff = false, -- Toggle with `:Gitsigns toggle_word_diff`
				diff_opts = {
					algorithm = "histogram", -- 与现代 Git / CodeDiff 对齐，避免函数间空行偏移
				},
				watch_gitdir = {
					follow_files = true,
				},
				auto_attach = true,
				attach_to_untracked = false,
				current_line_blame = true, -- Toggle with `:Gitsigns toggle_current_line_blame`
				current_line_blame_opts = {
					virt_text = true,
					virt_text_pos = "right_align", -- 右对齐显示，避免与行尾行内诊断重叠截断
					delay = 500,
					ignore_whitespace = false,
					virt_text_priority = 100,
					use_focus = true,
				},
				current_line_blame_formatter = "<author>, <author_time:%R> - <summary>",
				sign_priority = 6,
				update_debounce = 100,
				status_formatter = nil, -- Use default
				max_file_length = 40000, -- Disable if file is longer than this (in lines)
				preview_config = {
					-- Options passed to nvim_open_win
					border = "single",
					style = "minimal",
					relative = "cursor",
					row = 0,
					col = 1,
				},
			})
		end,
	},
}
