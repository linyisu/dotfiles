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
			{ "<leader>jb", "<cmd>JJBond<cr>", desc = "打开 jj-bond" },
		},
		opts = {},
	},
	{
		-- VS Code 风格双层（行级 + 字符级）代码审查工具，支持 Git 与 Jujutsu
		"esmuellert/codediff.nvim",
		dependencies = { "MunifTanjim/nui.nvim" },
		cmd = "CodeDiff",
		keys = {
			{ "<leader>ga", function() toggle_codediff("explorer", "CodeDiff") end, desc = "开关差异审查 (CodeDiff)" },
			{ "<leader>gh", function() toggle_codediff("history", "CodeDiff history") end, desc = "开关提交历史 (CodeDiff)" },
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
				signcolumn = true, -- Toggle with `:Gitsigns toggle_signs`
				numhl = false, -- Toggle with `:Gitsigns toggle_numhl`
				linehl = false, -- Toggle with `:Gitsigns toggle_linehl`
				word_diff = false, -- Toggle with `:Gitsigns toggle_word_diff`
				watch_gitdir = {
					follow_files = true,
				},
				auto_attach = true,
				attach_to_untracked = false,
				current_line_blame = true, -- Toggle with `:Gitsigns toggle_current_line_blame`
				current_line_blame_opts = {
					virt_text = true,
					virt_text_pos = "eol", -- 'eol' | 'overlay' | 'right_align'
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
