return {

	-- require("plugins.editor.neo-tree"),
	require("plugins.editor.yazi"),
	-- require("plugins.editor.ai"),
	require("plugins.editor.comments"),
	require("plugins.editor.treesitter"),
	require("plugins.editor.fzf"),
	require("plugins.editor.outline"),
	require("plugins.editor.terminal"),
	require("plugins.editor.markdown"),
	require("plugins.editor.git"),
	require("plugins.editor.move"),
	require("plugins.editor.search"),
	{
		"windwp/nvim-ts-autotag",
		config = function()
			require("nvim-ts-autotag").setup({
				opts = {
					-- Defaults
					enable_close = true, -- Auto close tags
					enable_rename = true, -- Auto rename pairs of tags
					enable_close_on_slash = true, -- Auto close on trailing </
				},
			})
		end,
	},
	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		config = function()
			local npairs = require("nvim-autopairs")
			local cond = require("nvim-autopairs.conds")

			npairs.setup({
				check_ts = false, -- 不依赖 Treesitter 状态，任何时候都稳定补全括号
				enable_afterquote = false, -- 禁止在引号前输入括号时把右括号包到字符串末尾（如 res["Buzz"]）
				ignored_next_char = [=[[%w%%%.%`%$]]=], -- 允许在引号或 `[` 前就地配对 `[]` / `()`
				disable_filetype = { "TelescopePrompt", "spectre_panel", "snacks_picker_input", "vim" },
				fast_wrap = {
					chars = { "{", "[", "(", '"', "'" },
					pattern = string.gsub([[ [%'%"%)%>%]%)%}%,] ]], "%s+", ""),
					end_key = "$",
					keys = "qwertyuiopzxcvbnmasdfghjkl",
					check_comma = true,
					highlight = "Search",
					highlight_grey = "Comment",
				},
			})

			-- 引号紧贴已有引号前时仍不重复自动成对
			for _, q in ipairs({ '"', "'" }) do
				for _, rule in ipairs(npairs.get_rules(q)) do
					rule:with_pair(cond.not_after_regex([=[["']]=]))
				end
			end
		end,
	},
	{
		"echasnovski/mini.surround",
		event = "VeryLazy",
		opts = {
			mappings = {
				add = "gsa",
				delete = "gsd",
				find = "gsf",
				find_left = "gsF",
				highlight = "gsh",
				replace = "gsr",
				update_n_lines = "gsn",
			},
		},
	},
	{
		"HiPhish/rainbow-delimiters.nvim",
		event = { "BufReadPost", "BufNewFile" },
	},
}
