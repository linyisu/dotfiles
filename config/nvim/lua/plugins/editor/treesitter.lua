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
			multiline_threshold = 1, -- 每个外层作用域只占 1 行，避免多行函数参数占满顶部上下文
		},
		config = function(_, opts)
			require("treesitter-context").setup(opts)

			-- 锁定上下文浮窗的 scrolloff=0 且 topline=1，避免受全局 scrolloff=6 或滚轮影响出现底部空行
			local function pin_context_wins()
				for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
					if vim.w[win].treesitter_context or vim.w[win].treesitter_context_line_number then
						if vim.wo[win].scrolloff ~= 0 then
							vim.wo[win].scrolloff = 0
						end
						local view = vim.api.nvim_win_call(win, vim.fn.winsaveview)
						if view.topline ~= 1 or view.lnum ~= 1 then
							vim.api.nvim_win_call(win, function()
								vim.fn.winrestview({ topline = 1, lnum = 1 })
							end)
						end
					end
				end
			end

			local render = require("treesitter-context.render")
			local orig_open = render.open
			render.open = function(...)
				orig_open(...)
				pin_context_wins()
			end

			vim.api.nvim_create_autocmd("WinScrolled", {
				group = vim.api.nvim_create_augroup("TreesitterContextPinTop", { clear = true }),
				callback = pin_context_wins,
			})
		end,
		keys = {
			{
				"<leader>ut",
				function()
					require("treesitter-context").toggle()
				end,
				desc = "Toggle Treesitter Context",
			},
		},
	},
}
