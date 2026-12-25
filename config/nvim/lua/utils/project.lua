local M = {}

local markers = { ".jj", ".git", "Cargo.toml", "package.json", "go.mod" }

function M.buffer_root(buf)
	buf = buf or 0
	if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "" then
		local file = vim.api.nvim_buf_get_name(buf)
		if file ~= "" then
			return vim.fs.root(file, markers) or vim.fs.dirname(file)
		end
	end
	local cwd = vim.fn.getcwd()
	return vim.fs.root(cwd, markers) or cwd
end

function M.root()
	return M.buffer_root(0)
end

return M
