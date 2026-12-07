local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable", -- latest stable release
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

-- vim.fn.sign_define("DiagnosticSignError", { text = " ", texthl = "DiagnosticSignError" })
-- vim.fn.sign_define("DiagnosticSignWarn", { text = " ", texthl = "DiagnosticSignWarn" })
-- vim.fn.sign_define("DiagnosticSignInfo", { text = " ", texthl = "DiagnosticSignInfo" })
-- vim.fn.sign_define("DiagnosticSignHint", { text = "󰌵", texthl = "DiagnosticSignHint" })

vim.diagnostic.config({
	virtual_text = false,
	virtual_lines = false, -- LSP 启动后由 lspconfig.lua 按需开启 virtual_text
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = " ",
			[vim.diagnostic.severity.WARN] = " ",
			[vim.diagnostic.severity.INFO] = " ",
			[vim.diagnostic.severity.HINT] = "󰌵",
		},
	},
})

require("options")
require("lazy").setup("plugins")
require("keymap")
-- require("util")
require("autocmd")
require("colorscheme")

-- Optional machine-local Neovim overrides (config/nvim/lua/local.lua, gitignored)
pcall(require, "local")
-- require("plugins")

-- require("mason.config")
-- require("format")
-- require("config.neo-tree")
-- require("config.fzf")
-- require("config.blink")
-- require("config.yazi")
-- require("config.lualine")
-- require("config.bufferline")
