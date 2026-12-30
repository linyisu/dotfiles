return {
	"nvim-lualine/lualine.nvim",
	dependencies = { "nvim-tree/nvim-web-devicons" },
	opts = function()
		local c = {
			bg = "NONE",
			pill = "#24283b",
			text = "#c0caf5",
			muted = "#737aa2",
			dark = "#16161e",
			blue = "#7aa2f7",
			green = "#9ece6a",
			magenta = "#bb9af7",
			orange = "#ff9e64",
			yellow = "#e0af68",
			teal = "#1abc9c",
			red = "#f7768e",
		}

		local pill_theme = {
			normal = {
				a = { fg = c.dark, bg = c.blue, gui = "bold" },
				b = { fg = c.text, bg = c.pill },
				c = { fg = c.muted, bg = c.bg },
			},
			insert = {
				a = { fg = c.dark, bg = c.green, gui = "bold" },
				b = { fg = c.text, bg = c.pill },
				c = { fg = c.muted, bg = c.bg },
			},
			visual = {
				a = { fg = c.dark, bg = c.magenta, gui = "bold" },
				b = { fg = c.text, bg = c.pill },
				c = { fg = c.muted, bg = c.bg },
			},
			replace = {
				a = { fg = c.dark, bg = c.orange, gui = "bold" },
				b = { fg = c.text, bg = c.pill },
				c = { fg = c.muted, bg = c.bg },
			},
			command = {
				a = { fg = c.dark, bg = c.yellow, gui = "bold" },
				b = { fg = c.text, bg = c.pill },
				c = { fg = c.muted, bg = c.bg },
			},
			terminal = {
				a = { fg = c.dark, bg = c.teal, gui = "bold" },
				b = { fg = c.text, bg = c.pill },
				c = { fg = c.muted, bg = c.bg },
			},
			inactive = {
				a = { fg = c.muted, bg = c.bg },
				b = { fg = c.muted, bg = c.bg },
				c = { fg = c.muted, bg = c.bg },
			},
		}

		return {
			options = {
				theme = pill_theme,
				globalstatus = true,
				component_separators = { left = "", right = "" },
				section_separators = { left = "", right = "" },
				disabled_filetypes = { statusline = { "snacks_dashboard" } },
			},
			sections = {
				lualine_a = {
					{ "mode", separator = { left = "", right = "" }, padding = { left = 1, right = 1 } },
				},
				lualine_b = {
					{
						function()
							return require("utils.code_context").get()
						end,
						cond = function()
							return require("utils.code_context").get() ~= ""
						end,
						separator = { left = "", right = "" },
					},
					{
						"diagnostics",
						symbols = { error = " ", warn = " ", info = " ", hint = "󰌵 " },
						separator = { left = "", right = "" },
					},
				},
				lualine_c = {
					{
						function()
							if vim.bo.buftype == "terminal" then
								local name = vim.api.nvim_buf_get_name(0)
								local cmd = name:match("^term://.-//%d+:(.*)$") or ""
								local bin = vim.fn.fnamemodify(vim.trim(cmd):match("^%S+") or "", ":t")
								local shells = { sh = true, bash = true, zsh = true, fish = true, nu = true }
								if bin ~= "" and not shells[bin] then
									return " " .. bin
								end
								local cwd = vim.fn.fnamemodify(vim.uv.cwd() or "", ":t")
								return " " .. (cwd ~= "" and cwd or (bin ~= "" and bin or "terminal"))
							end
							local path = vim.fn.expand("%:~:.")
							return path ~= "" and path or ""
						end,
						color = { fg = c.text, bg = "NONE" },
					},
				},
				lualine_x = {
					{
						function()
							return require("utils.acm").status()
						end,
						cond = function()
							return require("utils.acm").status() ~= ""
						end,
						color = { fg = c.green, bg = "NONE", gui = "bold" },
					},
					{
						"diff",
						symbols = { added = "+", modified = "~", removed = "-" },
						color = { bg = "NONE" },
					},
				},
				lualine_y = {
					{
						"filetype",
						icon_only = false,
						fmt = function(ft)
							if ft == "snacks_picker_list" or ft == "snacks_picker_input" then
								return "Picker"
							elseif ft == "snacks_terminal" then
								return "Terminal"
							end
							return ft
						end,
						separator = { left = "", right = "" },
					},
				},
				lualine_z = {
					{
						function()
							return string.format("%d:%d · %s", vim.fn.line("."), vim.fn.col("."), vim.trim(vim.fn.printf("%3d%%%%", math.floor(vim.fn.line(".") * 100 / math.max(1, vim.fn.line("$"))))))
						end,
						separator = { left = "", right = "" },
						padding = { left = 1, right = 1 },
					},
				},
			},
			extensions = { "lazy", "fzf", "toggleterm", "trouble", "quickfix" },
		}
	end,
}
