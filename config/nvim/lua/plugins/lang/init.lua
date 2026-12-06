return {
	require("plugins.lang.rust"),
	require("plugins.lang.lua"),
	require("plugins.lang.flutter"),
	-- 原仓库 cradiy/inlay-hints.nvim 为私有或已删除，Neovim 0.10+ 已内置 inlay_hint 支持
	-- {
	-- 	"cradiy/inlay-hints.nvim",
	-- 	event = "LspAttach",
	-- 	dependencies = { "neovim/nvim-lspconfig" },
	-- 	config = function()
	-- 		require("inlay-hints").setup()
	-- 	end,
	-- },
	"mfussenegger/nvim-dap",
}
