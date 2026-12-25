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
	{
		"rachartier/tiny-inline-diagnostic.nvim",
		event = "LspAttach",
		priority = 1000,
		config = function()
			require("tiny-inline-diagnostic").setup({
				preset = "minimal",
				transparent_bg = true,
				transparent_cursorline = true,
				signs = {
					left = "",
					right = "",
					diag = "●",
					arrow = " ",
					up_arrow = " ",
					vertical = " │",
					vertical_end = " └",
				},
				blend = { factor = 0 },
				options = {
					overwrite_events = { "LspAttach", "DiagnosticChanged" },
					severity = {
						vim.diagnostic.severity.ERROR,
						vim.diagnostic.severity.WARN,
						vim.diagnostic.severity.INFO,
						vim.diagnostic.severity.HINT,
					},
					show_source = { enabled = false },
					show_code = false,
					show_related = { enabled = false },
					add_messages = {
						messages = true,
						display_count = false,
						use_max_severity = true,
						show_multiple_glyphs = false,
					},
					multilines = {
						enabled = false,
					},
					show_all_diags_on_cursorline = false,
					-- 固定按 72 列折行，避免 overflow.mode = "wrap" 在快速按 l 移动时因 virtcol("$") 抖动缩成竖排逐词换行
					break_line = {
						enabled = true,
						after = 72,
					},
					overflow = {
						mode = "oneline",
						padding = 0,
					},
					format = function(diagnostic)
						-- 只取第一行核心信息，过滤掉 Rust 冗长的 #[warn(...)] 多行说明；完整信息按 gl 或 <leader>rd 看浮窗
						return diagnostic.message:match("^[^\n]+") or diagnostic.message
					end,
					throttle = 50,
				},
			})
			vim.diagnostic.config({ virtual_text = false })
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
