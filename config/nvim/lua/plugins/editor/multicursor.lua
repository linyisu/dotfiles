return {
	"brenton-leighton/multiple-cursors.nvim",
	version = "*",
	opts = function()
		local saved_imaps = {}
		local conflict_keys = { "/", ">" }

		return {
			custom_key_maps = {
				-- 禁用插件默认对 <Space> 的右移劫持，防止覆盖 <leader> 导致 which-key 和连续按 <leader>m* 失效
				{ { "n", "x" }, "<Space>", nil },
			},
			-- 进入多光标时暂停补全、自动括号及 autotag 的 / > 劫持，确保所有字符逐字实时同步
			pre_hook = function()
				vim.b.completion = false
				local ok, npairs = pcall(require, "nvim-autopairs")
				if ok then
					npairs.disable()
				end
				saved_imaps = {}
				for _, lhs in ipairs(conflict_keys) do
					local m = vim.fn.maparg(lhs, "i", false, true)
					if m and m.buffer == 1 then
						saved_imaps[lhs] = m
						pcall(vim.keymap.del, "i", lhs, { buffer = 0 })
					end
				end
			end,
			post_hook = function()
				vim.b.completion = nil
				local ok, npairs = pcall(require, "nvim-autopairs")
				if ok then
					npairs.enable()
				end
				for lhs, m in pairs(saved_imaps) do
					pcall(vim.fn.mapset, "i", false, m)
				end
				saved_imaps = {}
			end,
		}
	end,
	keys = {
		-- 上下添加光标（避开 mini.move 占用的 <M-j>/<M-k>）
		{ "<M-Up>", "<Cmd>MultipleCursorsAddUp<CR>", mode = { "n", "i", "x" }, desc = "Add Cursor Above" },
		{ "<M-Down>", "<Cmd>MultipleCursorsAddDown<CR>", mode = { "n", "i", "x" }, desc = "Add Cursor Below" },
		{ "<leader>mk", "<Cmd>MultipleCursorsAddUp<CR>", mode = { "n", "x" }, desc = "Add Cursor Above" },
		{ "<leader>mj", "<Cmd>MultipleCursorsAddDown<CR>", mode = { "n", "x" }, desc = "Add Cursor Below" },
		-- 类似 VS Code Ctrl+d：逐个匹配加光标 / 跳过 / 全选匹配
		{
			"<C-n>",
			"<Cmd>MultipleCursorsAddJumpNextMatch<CR>",
			mode = { "n", "x" },
			desc = "Add Cursor Next Match",
		},
		{
			"<leader>mn",
			"<Cmd>MultipleCursorsJumpNextMatch<CR>",
			mode = { "n", "x" },
			desc = "Skip Next Match",
		},
		{
			"<leader>ma",
			"<Cmd>MultipleCursorsAddMatches<CR>",
			mode = { "n", "x" },
			desc = "Add Cursors to All Matches",
		},
		{
			"<leader>mx",
			"<Cmd>MultipleCursorsLock<CR>",
			mode = { "n", "x" },
			desc = "Lock / Unlock Cursors",
		},
		{
			"<C-LeftMouse>",
			"<Cmd>MultipleCursorsMouseAddDelete<CR>",
			mode = { "n", "i" },
			desc = "Toggle Cursor with Mouse",
		},
	},
	config = function(_, opts)
		require("multiple-cursors").setup(opts)

		local mc_ns = vim.api.nvim_create_namespace("multiple-cursors")
		local beam_ns = vim.api.nvim_create_namespace("MultipleCursorsEolBeam")

		local function is_insert_mode()
			return vim.api.nvim_get_mode().mode:sub(1, 1) == "i"
		end

		local function set_mc_hl()
			local hl = vim.api.nvim_set_hl
			if is_insert_mode() then
				-- 方案 B：Insert 模式下保留主光标细竖线；副光标在文字上用轻盈淡底 + 亮青下划线（零挤字、零抖动）
				hl(0, "MultipleCursorsCursor", { bg = "#2b385c", underline = true, sp = "#7dcfff" })
				hl(0, "MultipleCursorsLockedCursor", { bg = "#24283b", underline = true, sp = "#565f89" })
			else
				hl(0, "MultipleCursorsCursor", { fg = "#16161e", bg = "#6a8ee0", bold = true })
				hl(0, "MultipleCursorsLockedCursor", { fg = "#a9b1d6", bg = "#3b4261" })
			end
			hl(0, "MultipleCursorsVisual", { fg = "#ffffff", bg = "#3d59a1", bold = true })
			hl(0, "MultipleCursorsLockedVisual", { fg = "#c0caf5", bg = "#292e42" })
			hl(0, "MultipleCursorsBeam", { fg = "#7dcfff", bold = true })
			hl(0, "MultipleCursorsBeamLocked", { fg = "#565f89" })
		end

		-- 仅在行尾空白或空格处用 overlay 叠加细竖线 ▏（绝不使用 inline，彻底杜绝挤开文字）
		local function refresh_eol_beams()
			set_mc_hl()
			local buf = vim.api.nvim_get_current_buf()
			vim.api.nvim_buf_clear_namespace(buf, beam_ns, 0, -1)
			if not is_insert_mode() then
				return
			end

			local marks = vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, { details = true })
			for _, mark in ipairs(marks) do
				local row, col, details = mark[2], mark[3], mark[4]
				if details and details.priority == 9999 then
					local hl_group = details.hl_group
					if not hl_group and details.virt_text and details.virt_text[1] then
						hl_group = details.virt_text[1][2]
					end
					if hl_group == "MultipleCursorsCursor" or hl_group == "MultipleCursorsLockedCursor" then
						local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
						local ch = col < #line and line:sub(col + 1, col + 1) or ""
						if ch == "" or ch == " " then
							local beam_hl = hl_group == "MultipleCursorsLockedCursor"
									and "MultipleCursorsBeamLocked"
								or "MultipleCursorsBeam"
							pcall(vim.api.nvim_buf_set_extmark, buf, beam_ns, row, math.min(col, #line), {
								virt_text = { { "▏", beam_hl } },
								virt_text_pos = "overlay",
								hl_mode = "combine",
								priority = 10000,
							})
						end
					end
				end
			end
		end

		local extmarks = require("multiple-cursors.extmarks")
		for _, fn_name in ipairs({ "update_virtual_cursor_extmarks", "delete_virtual_cursor_extmarks", "clear" }) do
			local orig = extmarks[fn_name]
			if type(orig) == "function" then
				extmarks[fn_name] = function(...)
					local res = orig(...)
					refresh_eol_beams()
					return res
				end
			end
		end

		set_mc_hl()
		local augroup = vim.api.nvim_create_augroup("MultipleCursorsHighlights", { clear = true })
		vim.api.nvim_create_autocmd("ColorScheme", {
			group = augroup,
			callback = refresh_eol_beams,
		})
		vim.api.nvim_create_autocmd("ModeChanged", {
			group = augroup,
			pattern = { "*:i*", "i*:*" },
			callback = refresh_eol_beams,
		})
	end,
}
