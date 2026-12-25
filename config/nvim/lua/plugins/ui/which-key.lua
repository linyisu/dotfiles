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
				{ pattern = "文件树", icon = " ", color = "blue" },
				{ pattern = "首页", icon = "󰋜 ", color = "cyan" },
				{ pattern = "通知", icon = "󰂚 ", color = "yellow" },
				{ pattern = "禅模式", icon = "󰚀 ", color = "purple" },
				{ pattern = "放大", icon = "󰊓 ", color = "purple" },
				{ pattern = "yazi", icon = "󰇥 ", color = "yellow" },
				{ pattern = "全局搜索", icon = "󰱼 ", color = "green" },
				{ pattern = "搜索", icon = "󰍉 ", color = "green" },
				{ pattern = "查找", icon = " ", color = "blue" },
				{ pattern = "草稿", icon = "󰠮 ", color = "orange" },
				{ pattern = "命令", icon = " ", color = "azure" },
				{ pattern = "任务", icon = " ", color = "green" },
				{ pattern = "运行", icon = " ", color = "green" },
				{ pattern = "后台", icon = " ", color = "green" },
				{ pattern = "快捷键", icon = "󰌌 ", color = "cyan" },
				{ pattern = "插件管理", icon = "󰒲 ", color = "blue" },
				{ pattern = "诊断", icon = "󱖫 ", color = "yellow" },
				{ pattern = "终端", icon = " ", color = "azure" },
				{ pattern = "多光标", icon = "󰇀 ", color = "cyan" },
				{ pattern = "置顶", icon = " ", color = "yellow" },
				{ pattern = "会话", icon = "󰗼 ", color = "red" },
				{ pattern = "git", icon = "󰊢 ", color = "red" },
				{ pattern = "差异", icon = "󰊢 ", color = "red" },
				{ pattern = "jj", icon = " ", color = "purple" },
				{ pattern = "rust", icon = " ", color = "orange" },
				{ pattern = "重命名", icon = "󰑕 ", color = "orange" },
				{ pattern = "代码", icon = " ", color = "orange" },
				{ pattern = "大纲", icon = "󰙅 ", color = "cyan" },
				{ pattern = "符号", icon = "󰌗 ", color = "cyan" },
				{ pattern = "缓冲区", icon = " ", color = "cyan" },
				{ pattern = "文件", icon = " ", color = "cyan" },
				{ pattern = "窗口", icon = " ", color = "blue" },
				{ pattern = "切换", icon = "󰔡 ", color = "cyan" },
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

				-- 统一中文分组名称与图标
				{
					"<leader>b",
					group = "缓冲区",
					icon = { icon = " ", color = "cyan" },
					expand = function()
						return require("which-key.extras").expand.buf()
					end,
				},
				{ "<leader>c", group = "代码", icon = { icon = " ", color = "orange" } },
				{ "<leader>f", group = "查找", icon = { icon = " ", color = "blue" } },
				{ "<leader>g", group = "Git/审查", icon = { icon = "󰊢 ", color = "red" } },
				{ "<leader>j", group = "Jujutsu", icon = { icon = " ", color = "purple" } },
				{ "<leader>m", group = "多光标", icon = { icon = "󰇀 ", color = "cyan" } },
				{ "<leader>p", group = "置顶 (1-5)", icon = { icon = " ", color = "yellow" } },
				{ "<leader>q", group = "会话", icon = { icon = "󰗼 ", color = "red" } },
				{ "<leader>r", group = "运行/Rust", icon = { icon = " ", color = "green" } },
				{ "<leader>s", group = "搜索", icon = { icon = "󰍉 ", color = "green" } },
				{ "<leader>sn", group = "消息记录", icon = { icon = "󰂚 ", color = "yellow" } },
				{ "<leader>t", group = "终端", icon = { icon = " ", color = "azure" } },
				{ "<leader>u", group = "界面开关", icon = { icon = "󰙵 ", color = "cyan" } },
				{
					"<leader>w",
					group = "窗口",
					icon = { icon = " ", color = "blue" },
					proxy = "<c-w>",
					expand = function()
						return require("which-key.extras").expand.win()
					end,
				},
				{ "<leader>x", group = "诊断列表", icon = { icon = "󱖫 ", color = "yellow" } },

				-- 非 leader 前缀分组
				{ "[", group = "上一个" },
				{ "]", group = "下一个" },
				{ "g", group = "跳转" },
				{ "gs", group = "环绕编辑" },
				{ "z", group = "折叠/视图" },
				{ "gx", desc = "系统默认应用打开" },
			},
		},
	},
	keys = {
		{
			"<leader>?",
			function()
				require("which-key").show({ global = false })
			end,
			desc = "当前缓冲区快捷键",
		},
		{
			"<c-w><space>",
			function()
				require("which-key").show({ keys = "<c-w>", loop = true })
			end,
			desc = "窗口连续调整模式",
		},
	},
	config = function(_, opts)
		require("which-key").setup(opts)
	end,
}
