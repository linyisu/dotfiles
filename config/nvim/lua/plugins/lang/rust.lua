local initialized_clients = {}

local function run_flycheck(client, bufnr)
	if not client or client:is_stopped() or not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end
	if vim.api.nvim_buf_get_name(bufnr) == "" then
		return
	end
	pcall(function()
		client:notify("rust-analyzer/runFlycheck", {
			textDocument = { uri = vim.uri_from_bufnr(bufnr) },
		})
	end)
end

vim.g.rustaceanvim = {
	tools = {
		on_initialized = function(_, client_id)
			initialized_clients[client_id] = true
			local client = vim.lsp.get_client_by_id(client_id)
			if not client or client:is_stopped() then
				return
			end
			local current = vim.api.nvim_get_current_buf()
			if client.attached_buffers[current] then
				run_flycheck(client, current)
				return
			end
			for bufnr in pairs(client.attached_buffers) do
				if vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_buf_get_name(bufnr) ~= "" then
					run_flycheck(client, bufnr)
					return
				end
			end
		end,
	},
	server = {
		on_attach = function(client, bufnr)
			local function map(lhs, rhs, desc, mode)
				vim.keymap.set(mode or "n", lhs, rhs, {
					buffer = bufnr,
					silent = true,
					desc = desc,
				})
			end
			map("<leader>ce", "<Cmd>RustLsp expandMacro<CR>", "展开 Rust 宏")
			map("<leader>rr", "<Cmd>RustLsp runnables<CR>", "运行 Rust 目标")
			map("<leader>rt", "<Cmd>RustLsp testables<CR>", "运行 Rust 测试")
			map("<leader>rd", "<Cmd>RustLsp renderDiagnostic<CR>", "Rust 诊断详情")
			map("<leader>re", "<Cmd>RustLsp explainError<CR>", "解释 Rust 错误码")
			map("<leader>rm", "<Cmd>RustLsp expandMacro<CR>", "展开 Rust 宏")
			map("<leader>rc", "<Cmd>RustLsp openCargo<CR>", "打开 Cargo.toml")
			map("<leader>rp", "<Cmd>RustLsp parentModule<CR>", "跳转到父模块")
			map("<leader>rj", "<Cmd>RustLsp joinLines<CR>", "Rust 智能合并行", { "n", "x" })
			map("<leader>rD", "<Cmd>RustLsp openDocs<CR>", "打开 docs.rs 文档")
			if initialized_clients[client.id] then
				run_flycheck(client, bufnr)
			end
		end,
		default_settings = {
			["rust-analyzer"] = {
				cargo = {
					buildScripts = {
						enable = false,
					},
				},
				check = {
					command = "clippy",
					extraArgs = {
						"--no-deps",
						"--message-format=json-diagnostic-rendered-ansi",
					},
					workspace = false,
				},
				inlayHints = {
					enabled = true,
				},
				procMacro = {
					enable = true,
				},
			},
		},
	},
	dap = {},
}

return {
	{
		"Saecki/crates.nvim",
		event = { "BufRead Cargo.toml" },
		opts = {
			completion = {
				crates = {
					enabled = true,
				},
			},
			lsp = {
				enabled = true,
				actions = true,
				completion = true,
				hover = true,
			},
		},
	},
	{
		"mrcjkb/rustaceanvim",
		version = "^6",
		lazy = false,
	},
}
