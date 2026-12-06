return {
	require("plugins.lsp.blink"),
	require("plugins.lsp.format"),
	require("plugins.lsp.lspconfig"),
	{
		"williamboman/mason.nvim",
		config = function()
			require("mason").setup({})
		end,
	},
	{ "b0o/schemastore.nvim", lazy = true },
	{
		"williamboman/mason-lspconfig.nvim",
		opts = {
			-- rust_analyzer 由 rustaceanvim 单独管理，避免与 mason-lspconfig 重复启动两个实例
			automatic_enable = {
				exclude = { "rust_analyzer" },
			},
			ensure_installed = {
				"lua_ls",
				"html",
				"ruff",
				"basedpyright",
				"taplo",
				"bashls",
				"jsonls",
				"vtsls",
				"cssls",
			},
		},
	},
}
