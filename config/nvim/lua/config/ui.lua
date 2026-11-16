-- File tree, file tabs, and fuzzy jumping.

-- File tree -------------------------------------------------------------------
require("nvim-tree").setup({
    view = { width = 34 },
    renderer = {
        group_empty = true,
        indent_markers = { enable = true },
    },
    git = { enable = true },
    diagnostics = { enable = true },
    -- Follow the file you are editing; useful when jumping around a project.
    update_focused_file = { enable = true, update_root = false },
    -- `nvim .` opens the tree instead of netrw.
    hijack_directories = { enable = true },
    actions = { open_file = { window_picker = { enable = false } } },
})

-- File tabs -------------------------------------------------------------------
-- bufferline shows open buffers as tabs. Note it takes over the tabline, so
-- Neovim's own `:tabnew` windows are not the primary way to switch files here.
vim.opt.showtabline = 2

require("bufferline").setup({
    options = {
        mode = "buffers",
        numbers = "ordinal",
        diagnostics = "nvim_lsp",
        show_buffer_close_icons = true,
        show_close_icon = false,
        separator_style = "thin",
        offsets = {
            { filetype = "NvimTree", text = "Explorer", padding = 1 },
        },
    },
})

-- Fuzzy jumper -----------------------------------------------------------------
require("mini.pick").setup({
    window = { config = { border = "rounded" } },
})

local function pick(builtin)
    return function()
        require("mini.pick").builtin[builtin]()
    end
end

local map = function(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { desc = desc, silent = true })
end

-- Tree
map("<leader>e", "<cmd>NvimTreeToggle<cr>", "Tree: toggle")
map("<leader>E", "<cmd>NvimTreeFindFile<cr>", "Tree: reveal current file")

-- Tabs (buffers)
map("<S-l>", "<cmd>BufferLineCycleNext<cr>", "Tab: next")
map("<S-h>", "<cmd>BufferLineCyclePrev<cr>", "Tab: previous")
map("<leader>bd", "<cmd>bdelete<cr>", "Tab: close current")
map("<leader>bo", "<cmd>BufferLineCloseOthers<cr>", "Tab: close the others")
for i = 1, 9 do
    map("<leader>" .. i, "<cmd>BufferLineGoToBuffer " .. i .. "<cr>", "Tab: go to " .. i)
end

-- Jumping
map("<leader>ff", pick("files"), "Find: files")
map("<leader>fb", pick("buffers"), "Find: open buffers")
map("<leader>fg", pick("grep_live"), "Find: text in project")
map("<leader>fh", pick("help"), "Find: help")

-- Keep the mode visible even with a single editing window.
vim.opt.laststatus = 3
local statusline = require("mini.statusline")
statusline.setup({
    content = {
        active = function()
            local mode, mode_hl = statusline.section_mode({ trunc_width = 0 })
            return statusline.combine_groups({
                { hl = "UserStatusMode" .. mode_hl, strings = { mode } },
                { hl = "UserStatusText", strings = {
                    statusline.section_diagnostics({ trunc_width = 80 }),
                } },
                "%<",
                { hl = "UserStatusText", strings = {
                    "%t%m%r",
                } },
                "%=",
                { hl = "UserStatusMuted", strings = { vim.bo.filetype } },
                { hl = "UserStatusMuted", strings = { "%l:%c  %p%%" } },
            })
        end,
    },
})

-- Use foreground accents without solid statusline segments.
local function statusline_highlights()
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    local comment = vim.api.nvim_get_hl(0, { name = "Comment", link = false })
    vim.api.nvim_set_hl(0, "StatusLine", { fg = normal.fg, bg = "NONE" })
    vim.api.nvim_set_hl(0, "UserStatusText", { fg = normal.fg, bg = "NONE" })
    vim.api.nvim_set_hl(0, "UserStatusMuted", { fg = comment.fg, bg = "NONE" })
    for _, mode in ipairs({ "Normal", "Insert", "Visual", "Replace", "Command", "Other" }) do
        local name = "MiniStatuslineMode" .. mode
        local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
        vim.api.nvim_set_hl(0, "UserStatusMode" .. name, {
            fg = hl.bg or normal.fg, bg = "NONE", bold = true,
        })
    end
end
statusline_highlights()
vim.api.nvim_create_autocmd("ColorScheme", { callback = statusline_highlights })

map("<leader>?", function()
    require("mini.extra").pickers.keymaps()
end, "Help: search keymaps")

local clue = require("mini.clue")
clue.setup({
    triggers = {
        { mode = "n", keys = "<Leader>" },
        { mode = "x", keys = "<Leader>" },
        { mode = "n", keys = "<C-w>" },
        { mode = "n", keys = "g" },
        { mode = "n", keys = "[" },
        { mode = "n", keys = "]" },
    },
    clues = {
        { mode = "n", keys = "<Leader>b", desc = "+Buffers" },
        { mode = "n", keys = "<Leader>f", desc = "+Find" },
        { mode = "n", keys = "<Leader>l", desc = "+Language / diagnostics" },
        { mode = "n", keys = "<Leader>r", desc = "+Rust" },
        { mode = "n", keys = "<Leader>v", desc = "+Verilog" },
        clue.gen_clues.windows(),
        clue.gen_clues.g(),
        clue.gen_clues.square_brackets(),
    },
    window = { delay = 250, config = { width = 48, border = "rounded" } },
})
