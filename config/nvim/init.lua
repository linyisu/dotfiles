-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable",
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

-- 全局诊断图标（行内展示交由 tiny-inline-diagnostic.nvim 管理）
vim.diagnostic.config({
	virtual_text = false,
	virtual_lines = false,
	severity_sort = true,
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
require("autocmd")
require("colorscheme")

-- 可选的本机私有覆盖配置（lua/local.lua，已 gitignore）
pcall(require, "local")
