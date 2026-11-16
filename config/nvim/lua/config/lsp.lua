-- LSP configuration built on Neovim's own LSP client: no nvim-lspconfig needed,
-- servers are configured through `vim.lsp.config` / `vim.lsp.enable`.
--
-- Formatting on save goes through the LSP (Rust, C/C++, Python)
-- Verilog (*.v, *.sv) is excluded because verible-verilog-format forcefully splits
-- multi-port lists (e.g. `input a, b, c`) into separate lines. Use <leader>lf if needed.
vim.api.nvim_create_autocmd("BufWritePre", {
    pattern = { "*.rs", "*.c", "*.cpp", "*.cc", "*.cxx", "*.h", "*.hpp", "*.py" },
    desc = "Format buffers on save via LSP",
    callback = function(args)
        local bufnr = args.buf
        if not vim.bo[bufnr].modifiable or vim.bo[bufnr].buftype ~= "" then
            return
        end
        if #vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/formatting" }) == 0 then
            return
        end
        vim.lsp.buf.format({ bufnr = bufnr, async = false, timeout_ms = 3000 })
    end,
})

-- Neovim's bundled rust.vim guesses rustfmt's flags from a version it never
-- detects, so `:RustFmt` would invoke a removed `--write-mode` option. Let it
-- ask rustfmt instead; `<leader>rf` uses the LSP formatter above.
vim.g.rustfmt_detect_version = 1

local lsp_capabilities = require("blink.cmp").get_lsp_capabilities()

-- Only turn a server on when its executable is on $PATH. Enabling one that is
-- missing makes Neovim log "invalid config ... not executable" for every single
-- buffer, which buries real messages.
local function enable_if_installed(config_name, executable)
    vim.lsp.enable(config_name, vim.fn.executable(executable) == 1)
end

vim.lsp.config("rust_analyzer", {
    cmd = { "rust-analyzer" },
    filetypes = { "rust" },
    root_markers = { "Cargo.toml", "rust-project.json", ".git" },
    capabilities = lsp_capabilities,
    -- rust-analyzer answers inlayHint requests with an empty list while the crate
    -- is still loading and never sends `workspace/inlayHint/refresh` afterwards,
    -- so on a freshly opened buffer hints only appeared after the first edit.
    -- Re-request them whenever the server reports a loading phase as finished.
    handlers = {
        ["$/progress"] = function(err, result, ctx, config)
            vim.lsp.handlers["$/progress"](err, result, ctx, config) -- keep Nvim's progress tracking
            if not (result and result.value and result.value.kind == "end") then
                return
            end
            for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
                if
                    vim.api.nvim_buf_is_loaded(bufnr)
                    and #vim.lsp.get_clients({ bufnr = bufnr, id = ctx.client_id }) > 0
                    and vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
                then
                    vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
                end
            end
        end,
    },
    settings = {
        ["rust-analyzer"] = {
            cargo = {
                allFeatures = true,
                buildScripts = { enable = true },
                extraEnv = { RUST_BACKTRACE = "1" },
            },
            check = { command = "clippy" },
            imports = {
                granularity = { group = "module" },
                prefix = "self",
            },
            completion = {
                autoimport = { enable = true },
                postfix = { enable = true },
                callable = { snippets = "fill_arguments" },
            },
            inlayHints = {
                chainingHints = { enable = true },
                parameterHints = { enable = true },
                typeHints = { enable = true },
                closingBraceHints = { enable = true, minLines = 25 },
                closureReturnTypeHints = { enable = "never" },
                lifetimeElisionHints = { enable = "never" },
                reborrowHints = { enable = "never" },
            },
            diagnostics = { enable = true },
            procMacro = { enable = true },
            files = { excludeDirs = { ".git", "target" } },
        },
    },
})

enable_if_installed("rust_analyzer", "rust-analyzer")

-- C / C++: clangd -------------------------------------------------------------
vim.lsp.config("clangd", {
    cmd = {
        "clangd",
        "--background-index",
        "--clang-tidy",
        "--header-insertion=iwyu",
        "--completion-style=detailed",
        "--function-arg-placeholders",
        "--fallback-style=llvm",
    },
    filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
    root_markers = {
        ".clangd",
        ".clang-tidy",
        ".clang-format",
        "compile_commands.json",
        "compile_flags.txt",
        "CMakeLists.txt",
        ".git",
    },
    capabilities = require("blink.cmp").get_lsp_capabilities({
        offsetEncoding = { "utf-16" },
    }),
})
enable_if_installed("clangd", "clangd")

local function switch_source_header(bufnr)
    local client = vim.lsp.get_clients({ bufnr = bufnr, name = "clangd" })[1]
    if not client then
        vim.notify("clangd not attached", vim.log.levels.WARN)
        return
    end
    client:request("textDocument/switchSourceHeader", { uri = vim.uri_from_bufnr(bufnr) }, function(err, result)
        if err then
            vim.notify("Error switching header/source: " .. tostring(err), vim.log.levels.ERROR)
            return
        end
        if not result or result == "" then
            vim.notify("Corresponding header/source not found", vim.log.levels.INFO)
            return
        end
        vim.api.nvim_command("edit " .. vim.uri_to_fname(result))
    end, bufnr)
end

vim.api.nvim_create_user_command("ClangdSwitchSourceHeader", function()
    switch_source_header(vim.api.nvim_get_current_buf())
end, { desc = "Switch between C/C++ source and header" })

-- Python: pyright & ruff -------------------------------------------------------
vim.lsp.config("pyright", {
    cmd = { "pyright-langserver", "--stdio" },
    filetypes = { "python" },
    root_markers = {
        "pyproject.toml",
        "setup.py",
        "setup.cfg",
        "requirements.txt",
        "Pipfile",
        "pyrightconfig.json",
        ".git",
    },
    capabilities = lsp_capabilities,
    settings = {
        python = {
            analysis = {
                autoSearchPaths = true,
                useLibraryCodeForTypes = true,
                diagnosticMode = "openFilesOnly",
            },
        },
    },
})
enable_if_installed("pyright", "pyright-langserver")

vim.lsp.config("ruff", {
    cmd = { "ruff", "server" },
    filetypes = { "python" },
    root_markers = { "pyproject.toml", "ruff.toml", ".ruff.toml", "setup.py", ".git" },
    capabilities = lsp_capabilities,
})
enable_if_installed("ruff", "ruff")

-- Verilog / SystemVerilog: verible & svls -------------------------------------
-- `--ruleset=none` shuts off pedantic style rules (trailing spaces, line length,
-- generate block naming, module-filename) while retaining real syntax error checking.
vim.lsp.config("verible", {
    cmd = {
        "verible-verilog-ls",
        "--ruleset=none",
    },
    filetypes = { "verilog", "systemverilog" },
    root_markers = { ".rules.verible_lint", "verilog.prj", ".git" },
    capabilities = lsp_capabilities,
})
enable_if_installed("verible", "verible-verilog-ls")

vim.lsp.config("svls", {
    cmd = { "svls" },
    filetypes = { "verilog", "systemverilog" },
    root_markers = { ".svls.toml", ".git" },
    capabilities = lsp_capabilities,
})
enable_if_installed("svls", "svls")

-- Diagnostics -----------------------------------------------------------------
vim.diagnostic.config({
    virtual_text = { spacing = 4, prefix = "●" },
    severity_sort = true,
    float = { border = "rounded", source = true, max_width = 100 },
    update_in_insert = false,
    underline = true,
})

-- Full diagnostics are opened explicitly with <leader>ld.

-- Per-buffer LSP features -----------------------------------------------------
vim.api.nvim_create_autocmd("LspAttach", {
    desc = "Enable LSP inlay hints and keymaps per buffer",
    callback = function(args)
        local bufnr = args.buf
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if not client then
            return
        end

        if client:supports_method("textDocument/inlayHint") then
            vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
        end

        -- Shortcuts people expect from other editors. Nvim 0.11+ ships the `gr*`
        -- family (`grn` rename, `gra` code action, `grr` references, `gri`
        -- implementation, `grt` type definition) but no `gd`/`K`.
        local function imap(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc })
        end
        imap("gd", vim.lsp.buf.definition, "LSP: go to definition")
        imap("gD", vim.lsp.buf.declaration, "LSP: go to declaration")
        imap("K", vim.lsp.buf.hover, "LSP: hover docs")
    end,
})
