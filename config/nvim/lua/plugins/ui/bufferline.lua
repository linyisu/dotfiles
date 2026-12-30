local function build_highlights()
	local hl = {
		fill = { bg = "NONE" },
		background = { fg = "#565f89", bg = "NONE" },
		buffer_visible = { fg = "#737aa2", bg = "NONE" },
		buffer_selected = { fg = "#c0caf5", bg = "NONE", bold = true, italic = false },
		close_button = { fg = "#414868", bg = "NONE" },
		close_button_visible = { fg = "#565f89", bg = "NONE" },
		close_button_selected = { fg = "#737aa2", bg = "NONE" },
		modified = { fg = "#e0af68", bg = "NONE" },
		modified_visible = { fg = "#e0af68", bg = "NONE" },
		modified_selected = { fg = "#e0af68", bg = "NONE" },
		duplicate = { fg = "#565f89", bg = "NONE", italic = true },
		duplicate_visible = { fg = "#737aa2", bg = "NONE", italic = true },
		duplicate_selected = { fg = "#9aa5ce", bg = "NONE", italic = true },
		separator = { fg = "NONE", bg = "NONE" },
		separator_visible = { fg = "NONE", bg = "NONE" },
		separator_selected = { fg = "NONE", bg = "NONE" },
		indicator_visible = { fg = "#3b4261", bg = "NONE" },
		indicator_selected = { fg = "#7aa2f7", bg = "NONE" },
		offset_separator = { fg = "#292e42", bg = "NONE" },
		diagnostic = { bg = "NONE" },
		diagnostic_visible = { bg = "NONE" },
		diagnostic_selected = { bg = "NONE", bold = true },
		tab = { fg = "#565f89", bg = "NONE" },
		tab_selected = { fg = "#c0caf5", bg = "NONE", bold = true },
		tab_close = { fg = "#565f89", bg = "NONE" },
	}
	-- 统一各诊断级别在透明 Tab 栏上的配色
	for level, color in pairs({
		hint = "#1abc9c",
		info = "#0db9d7",
		warning = "#e0af68",
		error = "#f7768e",
	}) do
		hl[level] = { fg = color, bg = "NONE" }
		hl[level .. "_visible"] = { fg = color, bg = "NONE" }
		hl[level .. "_selected"] = { fg = color, bg = "NONE", bold = true }
		hl[level .. "_diagnostic"] = { fg = color, bg = "NONE" }
		hl[level .. "_diagnostic_visible"] = { fg = color, bg = "NONE" }
		hl[level .. "_diagnostic_selected"] = { fg = color, bg = "NONE", bold = true }
	end
	return hl
end

return {
	"akinsho/bufferline.nvim",
	event = "UIEnter",
	keys = {
		{ "<leader>bp", "<Cmd>BufferLineTogglePin<CR>", desc = "Toggle Pin" },
		{ "<leader>bo", "<Cmd>BufferLineCloseOthers<CR>", desc = "Delete Other Buffers" },
		{ "<leader>bP", "<Cmd>BufferLineGroupClose ungrouped<CR>", desc = "Delete Non-Pinned Buffers" },
		{ "<leader>br", "<Cmd>BufferLineCloseRight<CR>", desc = "Delete Buffers to the Right" },
		{ "<leader>bl", "<Cmd>BufferLineCloseLeft<CR>", desc = "Delete Buffers to the Left" },
		{ "<S-h>", "<cmd>BufferLineCyclePrev<cr>", desc = "Prev Buffer" },
		{ "<S-l>", "<cmd>BufferLineCycleNext<cr>", desc = "Next Buffer" },
		{ "[b", "<cmd>BufferLineCyclePrev<cr>", desc = "Prev Buffer" },
		{ "]b", "<cmd>BufferLineCycleNext<cr>", desc = "Next Buffer" },
		{ "[B", "<cmd>BufferLineMovePrev<cr>", desc = "Move Buffer Prev" },
		{ "]B", "<cmd>BufferLineMoveNext<cr>", desc = "Move Buffer Next" },
	},
	opts = {
		options = {
			close_command = function(n) require("utils.buffers").close(n) end,
			right_mouse_command = function(n) require("utils.buffers").close(n) end,
			diagnostics = "nvim_lsp",
			always_show_bufferline = true,
			show_buffer_close_icons = true,
			show_close_icon = false,
			buffer_close_icon = "󰅖",
			modified_icon = "●",
			tab_size = 14,
			max_name_length = 22,
			separator_style = { "", "" },
			indicator = { icon = "▎", style = "icon" },
			diagnostics_indicator = function(_, _, diag)
				local icons = require("config").icons.diagnostics
				local ret = (diag.error and icons.Error .. diag.error .. " " or "")
					.. (diag.warning and icons.Warn .. diag.warning or "")
				return vim.trim(ret)
			end,
			offsets = {
				{
					filetype = "snacks_terminal",
					text = "",
					text_align = "left",
					separator = true,
				},
			},
		},
		highlights = build_highlights(),
	},
	config = function(_, opts)
		require("bufferline").setup(opts)

		-- 仅在 Dashboard 且无已打开文件时隐藏顶部空 Tab 栏；打开任意正常文件后永久常驻
		local function sync_tabline()
			local has_file_buf = false
			for _, b in ipairs(vim.api.nvim_list_bufs()) do
				if vim.api.nvim_buf_is_loaded(b) and vim.bo[b].buflisted and vim.bo[b].buftype == "" then
					local name = vim.api.nvim_buf_get_name(b)
					local ft = vim.bo[b].filetype
					if
						ft ~= "snacks_dashboard"
						and (name ~= "" or vim.api.nvim_buf_line_count(b) > 1 or vim.api.nvim_buf_get_lines(b, 0, 1, false)[1] ~= "")
					then
						has_file_buf = true
						break
					end
				end
			end
			vim.o.showtabline = has_file_buf and 2 or 0
		end

		local group = vim.api.nvim_create_augroup("BufferlineDashboardSync", { clear = true })
		vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete", "BufEnter", "BufWinEnter" }, {
			group = group,
			callback = function()
				vim.schedule(function()
					sync_tabline()
					pcall(nvim_bufferline)
				end)
			end,
		})
		vim.api.nvim_create_autocmd("User", {
			group = group,
			pattern = { "SnacksDashboardOpened", "SnacksDashboardClosed" },
			callback = function()
				vim.schedule(sync_tabline)
			end,
		})
		sync_tabline()
	end,
}
