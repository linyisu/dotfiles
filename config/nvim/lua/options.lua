-- Leader & 环境
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- 通用编辑与文件
vim.opt.clipboard = "unnamedplus"
vim.opt.completeopt = { "menu", "menuone", "noselect" }
vim.opt.swapfile = false -- 使用 undofile 持久化撤销，避免 .swp 触发 E325
vim.opt.undofile = true
vim.opt.autoread = true
vim.opt.confirm = true -- 未保存退出时弹出确认而非直接报错

-- 缩进（2 空格；单语言差异在 ftplugin/*.lua 覆盖）
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.breakindent = true
vim.opt.indentkeys:remove({ ":", "<:>" }) -- 输入冒号时不自动回退缩进
vim.opt.cinkeys:remove({ ":", "<:>" })

-- 滚动与视口
vim.opt.smoothscroll = true
vim.opt.scrolloff = 6
vim.opt.sidescrolloff = 8
vim.opt.scrollopt:append("hor") -- 双栏 scrollbind（如 CodeDiff）同步上下 + 左右滚动

-- 界面与窗口
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.cursorlineopt = "screenline,number"
vim.opt.showmode = false
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.o.winborder = "rounded"

-- 搜索
vim.opt.incsearch = true
vim.opt.hlsearch = false
vim.opt.ignorecase = true
vim.opt.smartcase = true
