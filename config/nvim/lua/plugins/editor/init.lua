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
			require("nvim-autopairs").setup({
				check_ts = false, -- 不依赖 Treesitter 状态，任何时候都稳定补全括号
				disable_filetype = { "TelescopePrompt", "vim" },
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
