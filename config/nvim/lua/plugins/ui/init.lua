return {
	require("plugins.ui.lualine"),
	require("plugins.ui.theme"),
	require("plugins.ui.snack"),
	require("plugins.ui.bufferline"),
	require("plugins.ui.noice"),
	require("plugins.ui.which-key"),
	{
		"folke/flash.nvim",
		event = "VeryLazy",
		vscode = true,
		---@type Flash.Config
		opts = {},
      -- stylua: ignore
      keys = {
          {
            "s",
            mode = { "n", "x", "o" },
            function() require("flash").jump() end,
            desc = "Flash"
          },
          {
            "S",
            mode = { "n", "o", "x" },
            function() require("flash").treesitter() end,
            desc = "Flash Treesitter"
          },
          {
            "r",
            mode = "o",
            function() require("flash").remote() end,
            desc = "Remote Flash"
          },
          {
            "R",
            mode = { "o", "x" },
            function() require("flash").treesitter_search() end,
            desc = "Treesitter Search"
          },
          {
            "<c-s>",
            mode = { "c" },
            function() require("flash").toggle() end,
            desc = "Toggle Flash Search"
          },
      },
	},
	{
		"folke/trouble.nvim",
		opts = {}, -- for default options, refer to the configuration section for custom setup.
		cmd = "Trouble",
		keys = {
			{
				"<leader>xx",
				"<cmd>Trouble diagnostics toggle<cr>",
				desc = "Diagnostics (Trouble)",
			},
			{
				"<leader>xX",
				"<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
				desc = "Buffer Diagnostics (Trouble)",
			},
			{
				"<leader>cs",
				"<cmd>Trouble symbols toggle focus=false<cr>",
				desc = "Symbols (Trouble)",
			},
			{
				"<leader>cl",
				"<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
				desc = "LSP Definitions / References (Trouble)",
			},
			{
				"<leader>xl",
				"<cmd>Trouble loclist toggle<cr>",
				desc = "Location List (Trouble)",
			},
			{
				"<leader>xq",
				"<cmd>Trouble qflist toggle<cr>",
				desc = "Quickfix List (Trouble)",
			},
		},
	},

	-- icons
	{
		"echasnovski/mini.icons",
		lazy = true,
		opts = {
			default = {
				-- 把默认的实心纸张 󰈔 全部换成细线条空心文档图标，全局统一且轻盈不刺眼
				file = { glyph = "", hl = "MiniIconsGrey" },
				extension = { glyph = "", hl = "MiniIconsGrey" },
				filetype = { glyph = "", hl = "MiniIconsGrey" },
			},
			file = {
				[".keep"] = { glyph = "󰊢", hl = "MiniIconsGrey" },
				["devcontainer.json"] = { glyph = "", hl = "MiniIconsAzure" },
				["Doxyfile"] = { glyph = "", hl = "MiniIconsBlue" },
				["justfile"] = { glyph = "󱁤", hl = "MiniIconsOrange" },
				["Justfile"] = { glyph = "󱁤", hl = "MiniIconsOrange" },
				["BUILD"] = { glyph = "", hl = "MiniIconsGreen" },
				["BUILD.bazel"] = { glyph = "", hl = "MiniIconsGreen" },
				["WORKSPACE"] = { glyph = "", hl = "MiniIconsGreen" },
				["MODULE.bazel"] = { glyph = "", hl = "MiniIconsGreen" },
				[".cargo-lock"] = { glyph = "󰌾", hl = "MiniIconsYellow" },
				[".cargo-artifact-lock"] = { glyph = "󰌾", hl = "MiniIconsYellow" },
				["CACHEDIR.TAG"] = { glyph = "󰓹", hl = "MiniIconsGrey" },
				["stdout"] = { glyph = "󰌱", hl = "MiniIconsGrey" },
				["stderr"] = { glyph = "󰌱", hl = "MiniIconsRed" },
			},
			extension = {
				osm = { glyph = "󰍎", hl = "MiniIconsGreen" },
				urdf = { glyph = "󰚩", hl = "MiniIconsCyan" },
				xacro = { glyph = "󰚩", hl = "MiniIconsCyan" },
				sdf = { glyph = "󰚩", hl = "MiniIconsCyan" },
				rviz = { glyph = "󰍹", hl = "MiniIconsPurple" },
				proto = { glyph = "󰿘", hl = "MiniIconsAzure" },
				mcap = { glyph = "󰆼", hl = "MiniIconsYellow" },
				bag = { glyph = "󰆼", hl = "MiniIconsYellow" },
				bzl = { glyph = "", hl = "MiniIconsGreen" },
				d2 = { glyph = "󰕘", hl = "MiniIconsPurple" },
				lock = { glyph = "󰌾", hl = "MiniIconsYellow" },
				log = { glyph = "󰌱", hl = "MiniIconsGrey" },
			},
			filetype = {
				dotenv = { glyph = "", hl = "MiniIconsYellow" },
			},
		},
		init = function()
			package.preload["nvim-web-devicons"] = function()
				require("mini.icons").mock_nvim_web_devicons()
				return package.loaded["nvim-web-devicons"]
			end
		end,
	},

	-- ui components
	{ "MunifTanjim/nui.nvim", lazy = true },
}
