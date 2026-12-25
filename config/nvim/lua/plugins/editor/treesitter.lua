vim.filetype.add({ extension = { wgsl = "wgsl" } })

return {
	{
		"nvim-treesitter/nvim-treesitter",
		build = ":TSUpdate",
		config = function()
			local ts = require("nvim-treesitter")
			ts.setup()
			ts.install({
				"c",
				"go",
				"gomod",
				"gowork",
				"gosum",
				"lua",
				"rust",
				-- "ron",
				"json",
				"bash",
				"typescript",
				-- "wgsl", -- 如需编写 WGSL 着色器，可在网络通畅时手动执行 :TSInstall wgsl
			})

			vim.api.nvim_create_autocmd("FileType", {
				callback = function(args)
					pcall(vim.treesitter.start, args.buf)
				end,
			})
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter-context",
		event = { "BufReadPost", "BufNewFile" },
		opts = {
			mode = "cursor",
			max_lines = 3,
		},
		keys = {
			{
				"<leader>ut",
				function()
					require("treesitter-context").toggle()
				end,
				desc = "顶部函数上下文",
			},
		},
	},
}
