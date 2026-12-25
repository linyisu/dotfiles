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

		-- 首页 Dashboard（固定 Elite 艺术字 + 12 套随机 2D 渐变色盘，默认居中排布）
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

		-- 缩进提示：关掉满屏静态灰线，内层作用域用圆角支架 ╭─│╰，顶层用细竖线兜底
		indent = {
			enabled = true,
			indent = { enabled = false },
			scope = { enabled = true, char = "▏", only_current = true },
			chunk = {
				enabled = true,
				only_current = true,
				char = {
					corner_top = "╭",
					corner_bottom = "╰",
					horizontal = "─",
					vertical = "│",
					arrow = "─",
				},
			},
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
		pkey("<leader>,", "buffers", "切换缓冲区"),
		pkey("<leader>/", "grep", "全局搜索文本"),
		pkey("<leader>:", "command_history", "命令历史"),
		pkey("<leader>n", "notifications", "通知历史"),
		{ "<leader>e", function() Snacks.explorer() end, desc = "文件树" },
		{ "<leader>h", function() Snacks.dashboard() end, desc = "首页" },

		-- Find（文件与项目）
		pkey("<leader>fb", "buffers", "已打开缓冲区"),
		{ "<leader>fc", function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end, desc = "查找配置文件" },
		pkey("<leader>ff", "files", "查找文件"),
		pkey("<leader>fg", "git_files", "查找 Git 文件"),
		pkey("<leader>fp", "projects", "切换项目"),
		pkey("<leader>fr", "recent", "最近打开文件"),

		-- Git（仅保留与 jj colocate 兼容的只读查看/跳转项）
		pkey("<leader>gc", "git_log", "Git 提交记录"),
		pkey("<leader>gl", "git_log", "Git 提交日志"),
		pkey("<leader>gL", "git_log_line", "当前行 Git 历史"),
		pkey("<leader>gs", "git_status", "Git 状态"),
		pkey("<leader>gd", "git_diff", "Git 差异块"),
		pkey("<leader>gf", "git_log_file", "当前文件 Git 历史"),
		{ "<leader>gb", function() Snacks.gitbrowse() end, mode = { "n", "x" }, desc = "浏览器打开 Git 链接" },

		-- Search（搜索与历史）
		pkey("<leader>sb", "lines", "搜索当前文件行"),
		pkey("<leader>sB", "grep_buffers", "搜索已打开缓冲区"),
		pkey("<leader>sg", "grep", "全局搜索文本"),
		pkey("<leader>sw", "grep_word", "搜索光标词/选中", { mode = { "n", "x" } }),
		pkey('<leader>s"', "registers", "搜索寄存器"),
		pkey("<leader>s/", "search_history", "搜索历史"),
		pkey("<leader>sa", "autocmds", "自动命令"),
		pkey("<leader>sc", "command_history", "命令历史"),
		pkey("<leader>sC", "commands", "所有命令"),
		pkey("<leader>sd", "diagnostics", "项目诊断"),
		pkey("<leader>sD", "diagnostics_buffer", "当前文件诊断"),
		pkey("<leader>sh", "help", "帮助文档"),
		pkey("<leader>sH", "highlights", "高亮组"),
		pkey("<leader>si", "icons", "图标搜索"),
		pkey("<leader>sj", "jumps", "跳转记录"),
		pkey("<leader>sk", "keymaps", "搜索快捷键"),
		pkey("<leader>sl", "loclist", "位置列表"),
		pkey("<leader>sm", "marks", "书签列表"),
		pkey("<leader>sM", "man", "Man 手册"),
		pkey("<leader>sp", "lazy", "搜索插件配置"),
		pkey("<leader>sq", "qflist", "Quickfix 列表"),
		pkey("<leader>sR", "resume", "恢复上次搜索"),
		pkey("<leader>su", "undo", "撤销历史"),
		pkey("<leader>uC", "colorschemes", "切换配色方案"),

		-- LSP 跳转与符号
		pkey("gd", "lsp_definitions", "跳转到定义"),
		pkey("gD", "lsp_declarations", "跳转到声明"),
		pkey("gr", "lsp_references", "查找引用", { nowait = true }),
		pkey("gI", "lsp_implementations", "跳转到实现"),
		pkey("gy", "lsp_type_definitions", "跳转到类型定义"),
		pkey("<leader>ss", "lsp_symbols", "当前文件符号"),
		pkey("<leader>sS", "lsp_workspace_symbols", "工作区符号"),

		-- 视图、Buffer 与其他工具
		{ "<leader>z", function() Snacks.zen() end, desc = "切换禅模式" },
		{ "<leader>Z", function() Snacks.zen.zoom() end, desc = "放大当前窗口" },
		{ "<leader>.", function() Snacks.scratch() end, desc = "开关草稿本" },
		{ "<leader>S", function() Snacks.scratch.select() end, desc = "选择草稿本" },
		{ "<leader>bd", function() require("utils.buffers").close() end, desc = "关闭当前缓冲区" },
		{ "<leader>cR", function() Snacks.rename.rename_file() end, desc = "重命名当前文件" },
		{ "<leader>un", function() Snacks.notifier.hide() end, desc = "关闭所有通知" },
		{ "]]", function() Snacks.words.jump(vim.v.count1) end, mode = { "n", "t" }, desc = "下一个同词引用" },
		{ "[[", function() Snacks.words.jump(-vim.v.count1) end, mode = { "n", "t" }, desc = "上一个同词引用" },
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
					end
				end
			end,
		})
		vim.api.nvim_create_autocmd("FileType", {
			group = dash_group,
			pattern = "snacks_dashboard",
			callback = function(ev)
				lock_dashboard_scroll(ev.buf)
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
				Snacks.toggle.option("spell", { name = "拼写检查" }):map("<leader>us")
				Snacks.toggle.option("wrap", { name = "自动换行" }):map("<leader>uw")
				Snacks.toggle.option("relativenumber", { name = "相对行号" }):map("<leader>uL")
				Snacks.toggle.diagnostics({ name = "诊断提示" }):map("<leader>ud")
				Snacks.toggle.line_number({ name = "行号" }):map("<leader>ul")
				Snacks.toggle
					.option("conceallevel", { name = "隐藏标记", off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2 })
					:map("<leader>uc")
				Snacks.toggle.treesitter({ name = "语法高亮" }):map("<leader>uT")
				Snacks.toggle
					.option("background", { off = "light", on = "dark", name = "深色背景" })
					:map("<leader>ub")
				Snacks.toggle.inlay_hints({ name = "内联提示" }):map("<leader>uh")
				Snacks.toggle.indent({ name = "缩进参考线" }):map("<leader>ug")
				Snacks.toggle.dim({ name = "聚焦暗化" }):map("<leader>uD")
			end,
		})
	end,
}
