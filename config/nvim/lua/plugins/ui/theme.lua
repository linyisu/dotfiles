return {
	{
		"folke/tokyonight.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			style = "night",
			transparent = true,
			terminal_colors = true,
			styles = {
				comments = { italic = true },
				keywords = { italic = true },
				sidebars = "transparent",
				floats = "transparent",
			},
			on_highlights = function(hl, c)
				local border = "#414868"
				local cursor_line = "#24283b"

				-- 1. 全局浮窗、边框、标题与底栏（全透明玻璃底 + 统一细灰蓝单边框，彻底消除厚实色边带）
				for _, g in ipairs({
					"NormalFloat",
					"Pmenu",
					"WhichKeyNormal",
					"NoiceMini",
					"NoiceCmdlinePopup",
					"BlinkCmpMenu",
					"BlinkCmpDoc",
					"BlinkCmpSignatureHelp",
					"FzfLuaNormal",
					"LazyNormal",
					"SnacksNormal",
					"SnacksNormalNC",
					"SnacksPicker",
					"SnacksPickerNormal",
					"SnacksPickerBox",
					"SnacksPickerList",
					"SnacksPickerInput",
					"SnacksPickerPreview",
					"SnacksInputNormal",
					"SnacksNotifierInfo",
					"SnacksNotifierWarn",
					"SnacksNotifierError",
					"SnacksNotifierDebug",
					"SnacksNotifierTrace",
				}) do
					hl[g] = { fg = c.fg, bg = "NONE" }
				end

				for _, g in ipairs({
					"FloatBorder",
					"WhichKeyBorder",
					"NoiceMiniBorder",
					"NoiceCmdlinePopupBorder",
					"BlinkCmpMenuBorder",
					"BlinkCmpDocBorder",
					"BlinkCmpSignatureHelpBorder",
					"FzfLuaBorder",
					"LspInfoBorder",
					"SnacksWinBorder",
					"SnacksPickerBorder",
					"SnacksPickerBoxBorder",
					"SnacksPickerInputBorder",
					"SnacksPickerListBorder",
					"SnacksPickerPreviewBorder",
					"SnacksInputBorder",
				}) do
					hl[g] = { fg = border, bg = "NONE" }
				end

				hl.SnacksNotifierBorderInfo = { fg = c.blue, bg = "NONE" }
				hl.SnacksNotifierBorderWarn = { fg = c.yellow, bg = "NONE" }
				hl.SnacksNotifierBorderError = { fg = c.red, bg = "NONE" }
				hl.SnacksNotifierBorderDebug = { fg = border, bg = "NONE" }
				hl.SnacksNotifierBorderTrace = { fg = c.purple, bg = "NONE" }

				for _, g in ipairs({
					"FloatTitle",
					"WhichKeyTitle",
					"NoiceCmdlinePopupTitle",
					"FzfLuaTitle",
					"SnacksPickerTitle",
					"SnacksPickerBoxTitle",
					"SnacksPickerInputTitle",
					"SnacksPickerListTitle",
					"SnacksPickerPreviewTitle",
					"SnacksInputTitle",
				}) do
					hl[g] = { fg = c.blue, bg = "NONE", bold = true }
				end

				hl.FloatFooter = { fg = c.comment, bg = "NONE" }
				hl.SnacksFooter = { fg = c.comment, bg = "NONE" }
				hl.SnacksFooterKey = { fg = c.blue, bg = "NONE", bold = true }
				hl.SnacksFooterDesc = { fg = c.comment, bg = "NONE" }
				hl.SnacksScratchKey = { fg = c.blue, bg = "NONE", bold = true }
				hl.SnacksScratchDesc = { fg = c.comment, bg = "NONE" }
				hl.PmenuSel = { fg = c.fg, bg = "#2e3c64", bold = true }
				hl.BlinkCmpMenuSelection = { fg = c.fg, bg = "#2e3c64", bold = true }

				-- 2. 编辑器基础框架
				hl.CursorLine = { bg = cursor_line }
				hl.CursorLineNr = { fg = c.blue, bold = true }
				hl.StatusLine = { fg = c.fg, bg = "NONE" }
				hl.StatusLineNC = { fg = c.fg_gutter, bg = "NONE" }
				hl.WinSeparator = { fg = c.bg_highlight, bg = "NONE" }
				hl.Visual = { bg = "#364a82" }
				hl.TreesitterContext = { bg = "#1f2335" }
				hl.TreesitterContextBottom = { sp = c.bg_highlight, underline = true }
				hl.TreesitterContextLineNumber = { fg = c.fg_gutter, bg = "#1f2335" }
				hl.TreesitterContextLineNumberBottom = { fg = c.fg_gutter, bg = "#1f2335", sp = c.bg_highlight, underline = true }

				-- 3. 诊断、未使用符号与同词高亮
				hl.DiagnosticUnderlineError = { sp = c.error, undercurl = true }
				hl.DiagnosticUnderlineWarn = { sp = c.warning, undercurl = true }
				hl.DiagnosticUnderlineInfo = { sp = c.info, undercurl = true }
				hl.DiagnosticUnderlineHint = { sp = c.hint, undercurl = true }
				hl.DiagnosticUnnecessary = { fg = "#6e78a0", italic = true }
				for _, g in ipairs({ "LspReferenceText", "LspReferenceRead", "LspReferenceWrite" }) do
					hl[g] = { bg = "#343e5e", bold = true }
				end

				-- 4. Snacks Explorer / Picker 文本与 Git 状态细节
				hl.SnacksWinBar = { fg = c.comment, bg = "NONE" }
				hl.SnacksWinBarNC = { fg = c.comment, bg = "NONE" }
				hl.SnacksPickerPrompt = { fg = c.blue, bg = "NONE" }
				hl.SnacksPickerTotals = { fg = c.comment, bg = "NONE" }
				hl.SnacksPickerListCursorLine = { bg = cursor_line, bold = true }
				hl.SnacksPickerFile = { fg = c.fg }
				hl.SnacksPickerDirectory = { fg = c.blue }
				hl.SnacksPickerDir = { fg = c.comment }
				hl.SnacksPickerTree = { fg = border }
				hl.SnacksPickerGitStatusUntracked = { fg = c.green }
				hl.SnacksPickerGitStatusModified = { fg = c.yellow }
				hl.SnacksPickerGitStatusAdded = { fg = c.green }
				hl.SnacksPickerGitStatusDeleted = { fg = c.red }
				hl.SnacksPickerGitStatusIgnored = { fg = c.comment }
				hl.SnacksPickerPathIgnored = { fg = c.comment }
				hl.SnacksPickerPathHidden = { fg = c.comment }

				-- 5. 默认文件图标、极淡作用域细竖线与行号 Git 染色（与文件树绿/黄/红一致，加粗提亮，避免与当前行蓝色冲突）
				hl.MiniIconsGrey = { fg = "#6e78a0" }
				hl.SnacksIndentScope = { fg = "#3b4261", nocombine = true }
				hl.GitSignsAddNr = { fg = c.green, bold = true }
				hl.GitSignsChangeNr = { fg = c.yellow, bold = true }
				hl.GitSignsDeleteNr = { fg = c.red, bold = true }
				hl.GitSignsStagedAddNr = { fg = "#73a857" }
				hl.GitSignsStagedChangeNr = { fg = "#b58d52" }
				hl.GitSignsStagedDeleteNr = { fg = "#c45d72" }
				hl.CodeDiffAddNr = { fg = c.green, bold = true }
				hl.CodeDiffDeleteNr = { fg = c.red, bold = true }
			end,
		},
	},
	{
		"catppuccin/nvim",
		name = "catppuccin",
		priority = 1000,
		opts = { transparent_background = true },
	},
	{
		"scottmckendry/cyberdream.nvim",
		lazy = false,
		priority = 1000,
		opts = { transparent = true },
	},
}
