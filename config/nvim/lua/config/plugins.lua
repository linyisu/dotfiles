-- Plugin management with Neovim's built-in `vim.pack` (no external plugin manager).
-- Plugins live in ~/.local/share/nvim/site/pack/core/opt/ and are tracked in
-- ~/.config/nvim/nvim-pack-lock.json.
--
--   :lua vim.pack.update()   review + apply updates
--   :lua vim.pack.del({"name"})
--
local gh = function(repo)
    return "https://github.com/" .. repo
end

vim.pack.add({
    gh("folke/tokyonight.nvim"),
    gh("nvim-treesitter/nvim-treesitter"), -- `main` branch, needs Nvim 0.12+
    gh("nvim-tree/nvim-web-devicons"), -- icons for the tree and the tab line
    gh("nvim-tree/nvim-tree.lua"), -- file tree
    gh("akinsho/bufferline.nvim"), -- file tabs
    gh("echasnovski/mini.nvim"), -- picker, pairs, statusline, and key hints
    gh("rafamadriz/friendly-snippets"), -- code snippets for all languages
    { src = gh("Saghen/blink.cmp"), version = "v1.10.2" }, -- fast completion engine
}, { load = true, confirm = false })

-- Colorscheme -----------------------------------------------------------------
require("tokyonight").setup({
    -- "night" is the original Tokyo Night; also available: "storm", "moon", "day"
    style = "night",
    styles = {
        comments = { italic = true },
        keywords = { italic = false },
        sidebars = "dark",
        floats = "dark",
    },
    dim_inactive = false,
    transparent = false,
})
vim.cmd.colorscheme("tokyonight")

-- Treesitter ------------------------------------------------------------------
-- Parsers are compiled on install/update; run `:TSUpdate` after upgrading the
-- plugin. Installing a parser requires the `tree-sitter` CLI (>= 0.26.1).
require("nvim-treesitter").install({
    "rust",
    "toml",
    "lua",
    "vim",
    "vimdoc",
    "query",
    "bash",
    "json",
    "yaml",
    "markdown",
    "markdown_inline",
    "c",
    "cpp",
    "python",
    "systemverilog",
})

vim.api.nvim_create_autocmd("FileType", {
    desc = "Treesitter highlighting (skipped when no parser is installed)",
    callback = function(args)
        pcall(vim.treesitter.start, args.buf)
    end,
})

-- Blink.cmp (Completion + Snippets) -------------------------------------------
require("blink.cmp").setup({
    keymap = {
        preset = "none",
        ["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
        ["<C-e>"] = { "hide" },
        ["<CR>"] = { "accept", "fallback" },
        ["<Tab>"] = { "snippet_forward", "select_next", "fallback" },
        ["<S-Tab>"] = { "snippet_backward", "select_prev", "fallback" },
        ["<Up>"] = { "select_prev", "fallback" },
        ["<Down>"] = { "select_next", "fallback" },
        ["<C-p>"] = { "select_prev", "fallback" },
        ["<C-n>"] = { "select_next", "fallback" },
        ["<C-b>"] = { "scroll_documentation_up", "fallback" },
        ["<C-f>"] = { "scroll_documentation_down", "fallback" },
    },
    appearance = {
        nerd_font_variant = "mono",
    },
    completion = {
        list = { selection = { preselect = false, auto_insert = false } },
        documentation = {
            auto_show = true,
            auto_show_delay_ms = 200,
            window = { border = "rounded" },
        },
        menu = {
            max_height = 12,
            winblend = 0,
            border = "rounded",
            draw = {
                columns = { { "kind_icon" }, { "label", "label_description", gap = 1 } },
                components = {
                    label = { width = { max = 80, fill = true }, ellipsis = true },
                    label_description = { width = { max = 20 }, ellipsis = true },
                },
            },
        },
    },
    sources = {
        default = { "lsp", "path", "snippets", "buffer" },
        providers = {
            lsp = {
                fallbacks = {}, -- Always show buffer words alongside LSP
            },
            snippets = {
                opts = {
                    friendly_snippets = true,
                    filter_snippets = function(ft, file)
                        -- Exclude low-quality verilog snippets from friendly-snippets
                        if ft == "verilog" or ft == "systemverilog" then
                            return not string.match(file, "friendly%-snippets")
                        end
                        return true
                    end,
                },
            },
        },
    },
    fuzzy = {
        implementation = "prefer_rust_with_warning",
    },
})
