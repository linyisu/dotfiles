local map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { desc = desc, silent = true })
end

-- Quality of life -------------------------------------------------------------
map("n", "<Esc>", "<cmd>nohlsearch<cr>", "Clear search highlight")
map("t", "<Esc>", [[<C-\><C-n>]], "Terminal: leave insert mode")
map("n", "<leader>ld", vim.diagnostic.open_float, "Diagnostics: float")
map({ "n", "v" }, "<leader>lf", function()
    vim.lsp.buf.format({ async = true })
end, "Format: LSP")

map("n", "<leader>li", function()
    local bufnr = vim.api.nvim_get_current_buf()
    local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
    vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })
end, "Inlay hints: toggle")

-- Rust ------------------------------------------------------------------------
-- `RustRun`/`RustTest`/`RustFmt`/`RustExpand` and `C*` come from Neovim's
-- bundled rust.vim, and they are buffer-local, so the mappings are too.
local function cargo_terminal(args)
    vim.cmd("botright split")
    vim.cmd("terminal cargo " .. args)
    vim.cmd("startinsert")
end

vim.api.nvim_create_autocmd("FileType", {
    pattern = "rust",
    desc = "Rust buffer-local keymaps",
    callback = function(args)
        local rust_map = function(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = args.buf, desc = desc, silent = true })
        end

        rust_map("<leader>rr", function()
            cargo_terminal("run")
        end, "Rust: cargo run")
        rust_map("<leader>rt", function()
            cargo_terminal("test")
        end, "Rust: cargo test")
        rust_map("<leader>rc", "<cmd>Ccheck<cr>", "Rust: cargo check (quickfix)")
        rust_map("<leader>rb", "<cmd>Cbuild<cr>", "Rust: cargo build (quickfix)")
        rust_map("<leader>rf", function()
            vim.lsp.buf.format({ bufnr = args.buf, async = true })
        end, "Rust: format buffer (rustfmt)")
        rust_map("<leader>re", "<cmd>RustExpand<cr>", "Rust: expand macro")
        rust_map("<leader>rx", "<cmd>RustRun<cr>", "Rust: run current file (rustc)")
        rust_map("<leader>rd", "<cmd>Cdoc --open<cr>", "Rust: build docs and open")
    end,
})

-- C / C++ ---------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
    pattern = { "c", "cpp" },
    desc = "C/C++ buffer-local keymaps",
    callback = function(args)
        vim.keymap.set("n", "<leader>ch", "<cmd>ClangdSwitchSourceHeader<cr>", {
            buffer = args.buf,
            desc = "C/C++: switch header/source",
            silent = true,
        })
    end,
})

-- Python ----------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
    pattern = "python",
    desc = "Python buffer-local keymaps",
    callback = function(args)
        vim.keymap.set("n", "<leader>pr", function()
            local file = vim.fn.expand("%")
            vim.cmd("botright split")
            vim.cmd("terminal python3 " .. vim.fn.shellescape(file))
            vim.cmd("startinsert")
        end, { buffer = args.buf, desc = "Python: run current file", silent = true })
    end,
})

-- Verilog / SystemVerilog -----------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
    pattern = { "verilog", "systemverilog" },
    desc = "Verilog buffer-local keymaps",
    callback = function(args)
        vim.keymap.set("n", "<leader>vc", function()
            local file = vim.fn.expand("%")
            vim.cmd("botright split")
            vim.cmd("terminal iverilog -o /tmp/a.out " .. vim.fn.shellescape(file))
            vim.cmd("startinsert")
        end, { buffer = args.buf, desc = "Verilog: compile with iverilog", silent = true })
    end,
})

-- Insert mode: auto-pairs ----------------------------------------------------
-- Bracket/quote pairing comes from mini.nvim.
-- Completion keys (<CR>, <Tab>, <S-Tab>, snippets) are managed by blink.cmp.
require("mini.pairs").setup()


-- Silence routine saves while preserving write errors and command arguments.
for _, command in ipairs({ "w", "write", "up", "update", "wa", "wall" }) do
    vim.keymap.set("ca", command, function()
        if vim.fn.getcmdtype() == ":" and vim.fn.getcmdline() == command then
            return "silent " .. command
        end
        return command
    end, { expr = true, desc = "Save without file information messages" })
end
