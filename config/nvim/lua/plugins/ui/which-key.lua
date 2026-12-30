return {
	"folke/which-key.nvim",
	event = "VeryLazy",
	opts_extend = { "spec" },
	opts = {
		preset = "modern",
		defaults = {},
		win = {
			border = "rounded",
			padding = { 1, 2 },
		},
		layout = {
			width = { min = 22 },
			spacing = 3,
		},
		icons = {
			separator = "➜",
			group = "+",
			rules = {
				{ pattern = "explorer", icon = " ", color = "blue" },
				{ pattern = "dashboard", icon = "󰋜 ", color = "cyan" },
				{ pattern = "notif", icon = "󰂚 ", color = "yellow" },
				{ pattern = "message", icon = "󰂚 ", color = "yellow" },
				{ pattern = "zen", icon = "󰚀 ", color = "purple" },
				{ pattern = "zoom", icon = "󰊓 ", color = "purple" },
				{ pattern = "yazi", icon = "󰇥 ", color = "yellow" },
				{ pattern = "grep", icon = "󰱼 ", color = "green" },
				{ pattern = "search", icon = "󰍉 ", color = "green" },
				{ pattern = "find", icon = " ", color = "blue" },
				{ pattern = "scratch", icon = "󰠮 ", color = "orange" },
				{ pattern = "command", icon = " ", color = "azure" },
				{ pattern = "competitest", icon = "󰙨 ", color = "green" },
				{ pattern = "acm", icon = "󰙨 ", color = "green" },
				{ pattern = "language", icon = "󰗊 ", color = "cyan" },
				{ pattern = "testcase", icon = "󰙨 ", color = "green" },
				{ pattern = "receive", icon = "󰇚 ", color = "cyan" },
				{ pattern = "run", icon = " ", color = "green" },
				{ pattern = "background", icon = " ", color = "green" },
				{ pattern = "keymap", icon = "󰌌 ", color = "cyan" },
				{ pattern = "lazy", icon = "󰒲 ", color = "blue" },
				{ pattern = "diagnostic", icon = "󱖫 ", color = "yellow" },
				{ pattern = "trouble", icon = "󱖫 ", color = "yellow" },
				{ pattern = "terminal", icon = " ", color = "azure" },
				{ pattern = "cursor", icon = "󰇀 ", color = "cyan" },
				{ pattern = "pin", icon = " ", color = "yellow" },
				{ pattern = "session", icon = "󰗼 ", color = "red" },
				{ pattern = "git", icon = "󰊢 ", color = "red" },
				{ pattern = "diff", icon = "󰊢 ", color = "red" },
				{ pattern = "jj", icon = " ", color = "purple" },
				{ pattern = "rust", icon = " ", color = "orange" },
				{ pattern = "rename", icon = "󰑕 ", color = "orange" },
				{ pattern = "code", icon = " ", color = "orange" },
				{ pattern = "outline", icon = "󰙅 ", color = "cyan" },
				{ pattern = "symbol", icon = "󰌗 ", color = "cyan" },
				{ pattern = "buffer", icon = " ", color = "cyan" },
				{ pattern = "file", icon = " ", color = "cyan" },
				{ pattern = "window", icon = " ", color = "blue" },
				{ pattern = "toggle", icon = "󰔡 ", color = "cyan" },
			},
		},
		spec = {
			{
				mode = { "n", "x" },
				-- 隐藏 1~5 置顶快捷跳转（按键依然生效，统一归入 <leader>p 提示）
				{ "<leader>1", hidden = true },
				{ "<leader>2", hidden = true },
				{ "<leader>3", hidden = true },
				{ "<leader>4", hidden = true },
				{ "<leader>5", hidden = true },

				-- 统一分组名称与图标
				{
					"<leader>b",
					group = "Buffers",
					icon = { icon = " ", color = "cyan" },
					expand = function()
						return require("which-key.extras").expand.buf()
					end,
				},
				{ "<leader>c", group = "Code", icon = { icon = " ", color = "orange" } },
				{ "<leader>f", group = "Find", icon = { icon = " ", color = "blue" } },
				{ "<leader>g", group = "Git / Diff", icon = { icon = "󰊢 ", color = "red" } },
				{ "<leader>j", group = "Jujutsu", icon = { icon = " ", color = "purple" } },
				{ "<leader>m", group = "Multicursor", icon = { icon = "󰇀 ", color = "cyan" } },
				{ "<leader>o", group = "CompetiTest", icon = { icon = "󰙨 ", color = "green" } },
				{ "<leader>p", group = "Pins (1-5)", icon = { icon = " ", color = "yellow" } },
				{ "<leader>q", group = "Session", icon = { icon = "󰗼 ", color = "red" } },
				{ "<leader>r", group = "Run / Rust", icon = { icon = " ", color = "green" } },
				{ "<leader>s", group = "Search", icon = { icon = "󰍉 ", color = "green" } },
				{ "<leader>sn", group = "Messages", icon = { icon = "󰂚 ", color = "yellow" } },
				{ "<leader>t", group = "Terminal", icon = { icon = " ", color = "azure" } },
				{ "<leader>u", group = "UI / Toggles", icon = { icon = "󰙵 ", color = "cyan" } },
				{
					"<leader>w",
					group = "Windows",
					icon = { icon = " ", color = "blue" },
					proxy = "<c-w>",
					expand = function()
						return require("which-key.extras").expand.win()
					end,
				},
				{ "<leader>x", group = "Diagnostics", icon = { icon = "󱖫 ", color = "yellow" } },

				-- 非 leader 前缀分组
				{ "[", group = "Prev" },
				{ "]", group = "Next" },
				{ "g", group = "Goto" },
				{ "gs", group = "Surround" },
				{ "z", group = "Fold / View" },
				{ "gx", desc = "Open with System App" },
			},
		},
	},
	keys = {
		{
			"<leader>?",
			function()
				require("which-key").show({ global = false })
			end,
			desc = "Buffer Local Keymaps",
		},
		{
			"<c-w><space>",
			function()
				require("which-key").show({ keys = "<c-w>", loop = true })
			end,
			desc = "Window Hydra Mode",
		},
	},
	config = function(_, opts)
		require("which-key").setup(opts)
	end,
}
