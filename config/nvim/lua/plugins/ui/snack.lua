-- 生成 Snacks.picker 快捷键项的简写辅助函数
local function pkey(lhs, source, desc, extra)
	local spec = {
		lhs,
		function()
			Snacks.picker[source]()
		end,
		desc = desc,
	}
	return extra and vim.tbl_extend("force", spec, extra) or spec
end

-- 仅纯实时全文搜索类（打开时列表为空）保持直接聚焦搜索框；其余所有默认有结果的列表都先看列表、按 / 才弹出搜索框
local search_first = {
	focus = "input",
	layout = {
		hidden = {},
		auto_hide = {},
	},
}

local picker_sources = {
	grep = search_first,
	grep_buffers = search_first,
	grep_word = search_first,
	explorer = {
		prompt = "   ",
		auto_close = false, -- 允许用 <C-l> 切去代码区而不强关侧边栏
		jump = { close = true }, -- 回车打开文件后自动收起侧边栏
		matcher = { sort_empty = false, fuzzy = true },
		layout = {
			preset = "sidebar",
			preview = false,
			hidden = { "input" },
			auto_hide = { "input" },
			layout = {
				backdrop = false,
				width = 26,
				min_width = 26,
				height = 0,
				position = "left",
				border = "none",
				box = "vertical",
				{
					win = "input",
					height = 1,
					border = "rounded",
					title = " Filter ",
					title_pos = "center",
				},
				{ win = "list", border = "none" },
			},
		},
		actions = {
			jump_left = function()
				vim.cmd("wincmd h")
			end,
			jump_right = function()
				vim.cmd("wincmd l")
			end,
		},
		win = {
			input = {
				keys = {
					["<C-h>"] = { "jump_left", mode = { "n", "i" }, nowait = true },
					["<C-l>"] = { "jump_right", mode = { "n", "i" }, nowait = true },
				},
			},
			list = {
				keys = {
					["h"] = "confirm",
					["l"] = "confirm",
					["<C-h>"] = { "jump_left", mode = { "n", "i" }, nowait = true },
					["<C-l>"] = { "jump_right", mode = { "n", "i" }, nowait = true },
				},
			},
		},
	},
}

return {
	"folke/snacks.nvim",
	priority = 1000,
	lazy = false,
	---@type snacks.Config
	opts = {
		bigfile = { enabled = false },
		explorer = { enabled = true },
		image = {
			enabled = true,
			doc = {
				enabled = true,
				inline = true,
				float = true,
				max_width = 80,
				max_height = 30,
			},
			convert = {
				notify = false,
			},
		},
		input = { enabled = true },
		quickfile = { enabled = true },
		scope = { enabled = true },
		scroll = { enabled = false },
		statuscolumn = { enabled = true },
		words = { enabled = true },

		-- 首页 Dashboard（Elite 渐变艺术字 + 经典快捷菜单 + 终端底部全宽漫步的小黑猫与小狐狸）
		dashboard = {
			enabled = true,
			preset = {
				keys = {
					{ icon = " ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
					{ icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
					{ icon = " ", key = "g", desc = "Find Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
					{ icon = " ", key = "r", desc = "Recent Files", action = ":lua Snacks.dashboard.pick('oldfiles')" },
					{ icon = " ", key = "c", desc = "Config", action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})" },
					{ icon = " ", key = "s", desc = "Restore Session", section = "session" },
					{ icon = "󰒲 ", key = "L", desc = "Lazy", action = ":Lazy", enabled = package.loaded.lazy ~= nil },
					{ icon = " ", key = "q", desc = "Quit", action = ":qa" },
				},
			},
			sections = {
				function(dashboard)
					return require("utils.dashboard_logo").section(dashboard)
				end,
				{ section = "keys", gap = 1, padding = 1 },
				{ section = "startup" },
			},
		},

		-- 缩进提示：关掉满屏静态灰线与横向支架，仅在当前作用域左侧显示一根极淡细竖线
		indent = {
			enabled = true,
			indent = { enabled = false },
			scope = { enabled = true, char = "▏", only_current = true },
			chunk = { enabled = false },
			animate = { enabled = false },
		},

		notifier = {
			enabled = true,
			timeout = 3000,
		},

		picker = {
			enabled = true,
			-- 全局默认先展示列表并隐藏搜索框（按 / 弹出过滤，按 Esc 清空并收起）；grep 等纯实时搜索在 sources 里单独覆盖
			focus = "list",
			layout = {
				hidden = { "input" },
				auto_hide = { "input" },
			},
			-- select / vscode 预设自带 hidden = { "preview" }，需显式合并 input 隐藏，确保所有下拉选单也先展示列表
			layouts = {
				select = {
					hidden = { "input", "preview" },
					auto_hide = { "input" },
				},
				vscode = {
					hidden = { "input", "preview" },
					auto_hide = { "input" },
				},
			},
			actions = {
				close_filter = function(picker)
					vim.cmd("stopinsert")
					picker.input:set("", "")
					picker:focus("list", { show = true })
				end,
			},
			win = {
				input = {
					keys = {
						["<Esc>"] = { "close_filter", mode = { "i", "n" } },
						["/"] = { "focus_list", mode = { "n" } },
						["<C-/>"] = { "focus_list", mode = { "n", "i" } },
						["<C-_>"] = { "focus_list", mode = { "n", "i" } },
					},
				},
				list = {
					keys = {
						["/"] = "focus_input",
						["<C-/>"] = "focus_input",
						["<C-_>"] = "focus_input",
					},
				},
			},
			icons = { files = { file = " " } },
			sources = picker_sources,
		},

		terminal = {
			auto_insert = false, -- 跳入终端窗口时保持 Normal，不强行切 TERMINAL 模式
		},

		styles = {
			dashboard = {
				wo = {
					scrolloff = 0,
					smoothscroll = false,
				},
			},
			notification = { border = "rounded", wo = { wrap = true } },
			notification_history = { border = "rounded" },
			scratch = { border = "rounded" },
			input = { border = "rounded" },
			terminal = {
				wo = {
					winbar = "",
					winhighlight = "Normal:Normal,NormalNC:Normal,WinBar:SnacksWinBar,WinBarNC:SnacksWinBarNC",
				},
				keys = {
					-- 仅内置终端生效（不影响 yazi / jj-bond）：Shift+Esc 零延迟退回 Normal，Ctrl+hjkl 直接切窗
					term_normal = { "<S-Esc>", "<C-\\><C-n>", mode = "t", desc = "Exit terminal mode" },
					nav_h = { "<C-h>", "<C-\\><C-n><C-w>h", mode = "t", desc = "Move to left window" },
					nav_j = { "<C-j>", "<C-\\><C-n><C-w>j", mode = "t", desc = "Move to lower window" },
					nav_k = { "<C-k>", "<C-\\><C-n><C-w>k", mode = "t", desc = "Move to upper window" },
					nav_l = { "<C-l>", "<C-\\><C-n><C-w>l", mode = "t", desc = "Move to right window" },
				},
			},
		},
	},

	keys = {
		-- 顶部常用入口
		pkey("<leader>,", "buffers", "Switch Buffer"),
		pkey("<leader>/", "grep", "Grep (Root)"),
		pkey("<leader>:", "command_history", "Command History"),
		pkey("<leader>n", "notifications", "Notification History"),
		{ "<leader>e", function() Snacks.explorer() end, desc = "File Explorer" },
		{ "<leader>h", function() Snacks.dashboard() end, desc = "Dashboard" },

		-- Find（文件与项目）
		pkey("<leader>fb", "buffers", "Buffers"),
		{ "<leader>fc", function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end, desc = "Find Config File" },
		pkey("<leader>ff", "files", "Find Files"),
		pkey("<leader>fg", "git_files", "Find Git Files"),
		pkey("<leader>fp", "projects", "Projects"),
		pkey("<leader>fr", "recent", "Recent Files"),

		-- Git（仅保留与 jj colocate 兼容的只读查看/跳转项）
		pkey("<leader>gc", "git_log", "Git Commits"),
		pkey("<leader>gl", "git_log", "Git Log"),
		pkey("<leader>gL", "git_log_line", "Git Log Line"),
		pkey("<leader>gs", "git_status", "Git Status"),
		pkey("<leader>gd", "git_diff", "Git Diff Hunks"),
		pkey("<leader>gf", "git_log_file", "Git Log File"),
		{ "<leader>gb", function() Snacks.gitbrowse() end, mode = { "n", "x" }, desc = "Git Browse" },

		-- Search（搜索与历史）
		pkey("<leader>sb", "lines", "Buffer Lines"),
		pkey("<leader>sB", "grep_buffers", "Grep Open Buffers"),
		pkey("<leader>sg", "grep", "Grep"),
		pkey("<leader>sw", "grep_word", "Grep Word / Selection", { mode = { "n", "x" } }),
		pkey('<leader>s"', "registers", "Registers"),
		pkey("<leader>s/", "search_history", "Search History"),
		pkey("<leader>sa", "autocmds", "Autocmds"),
		pkey("<leader>sc", "command_history", "Command History"),
		pkey("<leader>sC", "commands", "Commands"),
		pkey("<leader>sd", "diagnostics", "Diagnostics"),
		pkey("<leader>sD", "diagnostics_buffer", "Buffer Diagnostics"),
		pkey("<leader>sh", "help", "Help Pages"),
		pkey("<leader>sH", "highlights", "Highlights"),
		pkey("<leader>si", "icons", "Icons"),
		pkey("<leader>sj", "jumps", "Jumps"),
		pkey("<leader>sk", "keymaps", "Keymaps"),
		pkey("<leader>sl", "loclist", "Location List"),
		pkey("<leader>sm", "marks", "Marks"),
		pkey("<leader>sM", "man", "Man Pages"),
		pkey("<leader>sp", "lazy", "Search Plugin Spec"),
		pkey("<leader>sq", "qflist", "Quickfix List"),
		pkey("<leader>sR", "resume", "Resume Search"),
		pkey("<leader>su", "undo", "Undo History"),
		pkey("<leader>uC", "colorschemes", "Colorschemes"),

		-- LSP 跳转与符号
		pkey("gd", "lsp_definitions", "Goto Definition"),
		pkey("gD", "lsp_declarations", "Goto Declaration"),
		pkey("gr", "lsp_references", "References", { nowait = true }),
		pkey("gI", "lsp_implementations", "Goto Implementation"),
		pkey("gy", "lsp_type_definitions", "Goto Type Definition"),
		pkey("<leader>ss", "lsp_symbols", "LSP Symbols"),
		pkey("<leader>sS", "lsp_workspace_symbols", "LSP Workspace Symbols"),

		-- 视图、Buffer 与其他工具
		{ "<leader>z", function() Snacks.zen() end, desc = "Toggle Zen Mode" },
		{ "<leader>Z", function() Snacks.zen.zoom() end, desc = "Toggle Zoom" },
		{ "<leader>.", function() Snacks.scratch() end, desc = "Toggle Scratch Buffer" },
		{ "<leader>S", function() Snacks.scratch.select() end, desc = "Select Scratch Buffer" },
		{ "<leader>bd", function() require("utils.buffers").close() end, desc = "Delete Buffer" },
		{ "<leader>cR", function() Snacks.rename.rename_file() end, desc = "Rename File" },
		{ "<leader>un", function() Snacks.notifier.hide() end, desc = "Dismiss All Notifications" },
		{ "]]", function() Snacks.words.jump(vim.v.count1) end, mode = { "n", "t" }, desc = "Next Reference" },
		{ "[[", function() Snacks.words.jump(-vim.v.count1) end, mode = { "n", "t" }, desc = "Prev Reference" },
	},

	config = function(_, opts)
		require("snacks").setup(opts)
		require("utils.markdown_media").setup()

		-- Dashboard 内容能完整展示时彻底禁止滚动（屏蔽多连击滚轮 <2/3/4-ScrollWheel*> 与所有滚动键，并全局监听 WinScrolled 回锁）
		local dash_group = vim.api.nvim_create_augroup("user_dashboard_no_scroll", { clear = true })
		local scroll_keys = {
			"<ScrollWheelUp>",
			"<ScrollWheelDown>",
			"<ScrollWheelLeft>",
			"<ScrollWheelRight>",
			"<2-ScrollWheelUp>",
			"<2-ScrollWheelDown>",
			"<2-ScrollWheelLeft>",
			"<2-ScrollWheelRight>",
			"<3-ScrollWheelUp>",
			"<3-ScrollWheelDown>",
			"<3-ScrollWheelLeft>",
			"<3-ScrollWheelRight>",
			"<4-ScrollWheelUp>",
			"<4-ScrollWheelDown>",
			"<4-ScrollWheelLeft>",
			"<4-ScrollWheelRight>",
			"<S-ScrollWheelUp>",
			"<S-ScrollWheelDown>",
			"<C-ScrollWheelUp>",
			"<C-ScrollWheelDown>",
			"<C-e>",
			"<C-y>",
			"<C-d>",
			"<C-u>",
			"<C-f>",
			"<C-b>",
			"<PageUp>",
			"<PageDown>",
			"zt",
			"zz",
			"zb",
			"z<CR>",
			"z-",
			"z.",
		}

		local function fits_in_win(buf, win)
			if not (buf and vim.api.nvim_buf_is_valid(buf) and win and vim.api.nvim_win_is_valid(win)) then
				return true
			end
			return vim.api.nvim_buf_line_count(buf) <= vim.api.nvim_win_get_height(win)
		end

		local function clamp_dashboard_wins(buf)
			if not (buf and vim.api.nvim_buf_is_valid(buf)) then
				return
			end
			for _, win in ipairs(vim.fn.win_findbuf(buf)) do
				if fits_in_win(buf, win) then
					vim.api.nvim_win_call(win, function()
						local view = vim.fn.winsaveview()
						if view.topline ~= 1 or view.leftcol ~= 0 then
							vim.fn.winrestview({ topline = 1, leftcol = 0 })
						end
					end)
				end
			end
		end

		local function lock_dashboard_scroll(buf)
			if not buf or not vim.api.nvim_buf_is_valid(buf) or vim.b[buf].user_dash_scroll_locked then
				return
			end
			vim.b[buf].user_dash_scroll_locked = true

			for _, win in ipairs(vim.fn.win_findbuf(buf)) do
				vim.wo[win].scrolloff = 0
				vim.wo[win].smoothscroll = false
			end

			for _, lhs in ipairs(scroll_keys) do
				vim.keymap.set({ "n", "x", "v" }, lhs, function()
					local win = vim.api.nvim_get_current_win()
					return fits_in_win(buf, win) and "" or lhs
				end, { buffer = buf, expr = true, silent = true })
			end

			vim.api.nvim_create_autocmd("CursorMoved", {
				group = dash_group,
				buffer = buf,
				callback = function()
					clamp_dashboard_wins(buf)
				end,
			})
		end

		-- WinScrolled 的匹配目标是窗口而非 buffer，因此全局监听并兜底回锁所有 Dashboard 窗口（即使焦点在侧边栏）
		vim.api.nvim_create_autocmd("WinScrolled", {
			group = dash_group,
			callback = function()
				for _, win in ipairs(vim.api.nvim_list_wins()) do
					local buf = vim.api.nvim_win_get_buf(win)
					if vim.bo[buf].filetype == "snacks_dashboard" then
						clamp_dashboard_wins(buf)
					end
				end
			end,
		})

		vim.api.nvim_create_autocmd("User", {
			group = dash_group,
			pattern = "SnacksDashboardOpened",
			callback = function()
				for _, win in ipairs(vim.api.nvim_list_wins()) do
					local buf = vim.api.nvim_win_get_buf(win)
					if vim.bo[buf].filetype == "snacks_dashboard" then
						lock_dashboard_scroll(buf)
						require("utils.dashboard_pets").attach(buf)
					end
				end
			end,
		})
		vim.api.nvim_create_autocmd("FileType", {
			group = dash_group,
			pattern = "snacks_dashboard",
			callback = function(ev)
				lock_dashboard_scroll(ev.buf)
				vim.schedule(function()
					require("utils.dashboard_pets").attach(ev.buf)
				end)
			end,
		})
	end,

	init = function()
		vim.api.nvim_create_autocmd("User", {
			pattern = "VeryLazy",
			callback = function()
				_G.dd = function(...) Snacks.debug.inspect(...) end
				_G.bt = function() Snacks.debug.backtrace() end
				vim.print = _G.dd
				vim.ui.select = Snacks.picker.select

				-- 常用 UI 开关（<leader>u*）
				Snacks.toggle.option("spell", { name = "Spelling" }):map("<leader>us")
				Snacks.toggle.option("wrap", { name = "Wrap" }):map("<leader>uw")
				Snacks.toggle.option("relativenumber", { name = "Relative Number" }):map("<leader>uL")
				Snacks.toggle.diagnostics({ name = "Diagnostics" }):map("<leader>ud")
				Snacks.toggle.line_number({ name = "Line Numbers" }):map("<leader>ul")
				Snacks.toggle
					.option("conceallevel", { name = "Conceal", off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2 })
					:map("<leader>uc")
				Snacks.toggle.treesitter({ name = "Treesitter Highlight" }):map("<leader>uT")
				Snacks.toggle
					.option("background", { off = "light", on = "dark", name = "Dark Background" })
					:map("<leader>ub")
				Snacks.toggle.inlay_hints({ name = "Inlay Hints" }):map("<leader>uh")
				Snacks.toggle.indent({ name = "Indent Guides" }):map("<leader>ug")
				Snacks.toggle.dim({ name = "Dimming" }):map("<leader>uD")
				Snacks.toggle
					.new({
						id = "acm_mode",
						name = "ACM Mode (Persistent Listener)",
						get = function()
							return require("utils.acm").listening
						end,
						set = function(state)
							require("utils.acm").set_listening(state)
						end,
					})
					:map("<leader>ua")
			end,
		})
	end,
}
