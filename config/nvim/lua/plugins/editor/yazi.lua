local function yazi_title()
	local project = require("utils.project")
	return " 󰇥 Yazi · " .. vim.fn.fnamemodify(project.root(), ":~") .. " "
end

return {
	"mikavilpas/yazi.nvim",
	event = "VeryLazy",
	keys = {
		{
			"<leader>-",
			mode = { "n", "x" },
			"<cmd>Yazi<cr>",
			desc = "在当前文件打开 Yazi",
		},
		{
			"<leader>cw",
			"<cmd>Yazi cwd<cr>",
			desc = "在工作目录打开 Yazi",
		},
		{
			"<leader>cy",
			"<cmd>Yazi toggle<cr>",
			desc = "恢复上次 Yazi 位置",
		},
	},
	--- @type YaziConfig
	opts = {
		open_for_directories = false,
		clipboard_register = "+",
		yazi_floating_window_border = "rounded",
		keymaps = {
			show_help = "<f1>",
			replace_in_directory = false,
		},
		integrations = {
			grep_in_directory = "snacks.picker",
			grep_in_selected_files = "snacks.picker",
		},
		hooks = {
			before_opening_window = function(window)
				window.title = yazi_title()
				window.title_pos = "center"
			end,
			yazi_opened = function(_, yazi_buffer_id)
				for _, win in ipairs(vim.fn.win_findbuf(yazi_buffer_id)) do
					if vim.api.nvim_win_is_valid(win) then
						vim.api.nvim_win_set_config(win, {
							title = yazi_title(),
							title_pos = "center",
						})
					end
				end
			end,
		},
	},
}
