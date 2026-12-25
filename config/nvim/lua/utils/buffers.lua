local M = {}

local function open_dashboard_if_empty(win)
	if not vim.api.nvim_win_is_valid(win) then
		return
	end
	for _, b in ipairs(vim.api.nvim_list_bufs()) do
		if vim.bo[b].buflisted and vim.api.nvim_buf_get_name(b) ~= "" then
			return
		end
	end
	local cur = vim.api.nvim_win_get_buf(win)
	if vim.bo[cur].buftype ~= "" or vim.api.nvim_buf_get_name(cur) ~= "" or vim.bo[cur].modified then
		return
	end
	if vim.api.nvim_buf_line_count(cur) > 1 or (vim.api.nvim_buf_get_lines(cur, 0, 1, false)[1] or "") ~= "" then
		return
	end
	local saved_wo = {
		number = vim.wo[win].number,
		relativenumber = vim.wo[win].relativenumber,
		cursorline = vim.wo[win].cursorline,
		signcolumn = vim.wo[win].signcolumn,
		statuscolumn = vim.wo[win].statuscolumn,
		winhighlight = vim.wo[win].winhighlight,
		foldmethod = vim.wo[win].foldmethod,
		sidescrolloff = vim.wo[win].sidescrolloff,
	}
	local dash_buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_win_set_buf(win, dash_buf)
	pcall(vim.api.nvim_buf_delete, cur, { force = true })
	Snacks.dashboard.open({ buf = dash_buf, win = win })
	vim.api.nvim_create_autocmd("BufWinLeave", {
		buffer = dash_buf,
		once = true,
		callback = function()
			vim.schedule(function()
				if not vim.api.nvim_win_is_valid(win) then
					return
				end
				local next_buf = vim.api.nvim_win_get_buf(win)
				if vim.bo[next_buf].filetype == "snacks_dashboard" then
					return
				end
				for k, v in pairs(saved_wo) do
					pcall(vim.api.nvim_set_option_value, k, v, { scope = "local", win = win })
				end
			end)
		end,
	})
end

function M.close(buf)
	local lc = package.loaded["codediff.ui.lifecycle"]
	if lc and (buf == nil or buf == 0) then
		local tab = vim.api.nvim_get_current_tabpage()
		if lc.get_session(tab) then
			lc.close(tab)
			return
		end
	end
	local win = vim.api.nvim_get_current_win()
	Snacks.bufdelete(buf)
	vim.schedule(function()
		open_dashboard_if_empty(win)
	end)
end

return M
