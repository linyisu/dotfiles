return {
	require("plugins.lsp.blink"),
	require("plugins.lsp.format"),
	require("plugins.lsp.lspconfig"),
	{
		"williamboman/mason.nvim",
		opts_extend = { "ensure_installed" },
		opts = {
			ensure_installed = {
				"goimports",
				"gofumpt",
				"gomodifytags",
				"impl",
				"delve",
			},
		},
		config = function(_, opts)
			require("mason").setup(opts)
			local mr = require("mason-registry")
			mr.refresh(function()
				for _, tool in ipairs(opts.ensure_installed or {}) do
					if mr.has_package(tool) then
						local p = mr.get_package(tool)
						if not p:is_installed() and not p:is_installing() then
							p:install()
						end
					end
				end
			end)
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
				"gopls",
			},
		},
	},
}
