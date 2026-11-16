-- Verilog / SystemVerilog indentation -----------------------------------------
--
-- Neovim ships line-regex based indent scripts for Verilog and SystemVerilog.
-- They only indent the *body* of a module when `b:verilog_indent_modules` is
-- set, and that same knob adds a second indent level to the port list. Left
-- alone (the default) the port list looks right but everything after the
-- closing `);` snaps back to column 0 -- so pressing `o` on a port line gives
-- no indentation at all.
--
-- The stock script is still good at blocks (`begin`/`end`, `always`, `case`,
-- `generate`, continuations), so keep it and only add the one thing a line
-- regex cannot know: where the enclosing module (or interface/package/...)
-- starts. Tree-sitter answers that from the syntax tree, and the result is a
-- floor of one indent level for the contents of that construct.

local M = {}

-- Top-level constructs whose contents live one level deeper.
local SCOPE_TYPES = {
    module_declaration = true,
    interface_declaration = true,
    program_declaration = true,
    package_declaration = true,
    checker_declaration = true,
    primitive_declaration = true,
    config_declaration = true,
    class_declaration = true,
}

-- indentexpr function provided by $VIMRUNTIME/indent/<ft>.vim
local BASE_FN = {
    verilog = "GetVerilogIndent",
    systemverilog = "SystemVerilogIndent",
}

---Indent the stock indent script computes for the line `v:lnum` is on.
---@param filetype string
---@return integer
local function base_indent(filetype)
    local fn = BASE_FN[filetype]
    if not fn or vim.fn.exists("*" .. fn) ~= 1 then
        return 0
    end
    local ok, res = pcall(vim.fn[fn])
    if ok and type(res) == "number" then
        return res
    end
    return 0
end

---Find the enclosing top-level scope of `row` (0-based) and describe it.
---@param bufnr integer
---@param row integer
---@return { col: integer, first: integer, terminator: integer?, terminator_col: integer? }?
local function scope_at(bufnr, row)
    local ok, parser = pcall(vim.treesitter.get_parser, bufnr)
    if not ok or not parser then
        return nil
    end
    local parsed, trees = pcall(parser.parse, parser)
    if not parsed or not trees or not trees[1] then
        return nil
    end

    for child in trees[1]:root():iter_children() do
        if SCOPE_TYPES[child:type()] then
            local start_row, start_col, end_row = child:range()
            if row >= start_row and row <= end_row then
                local scope = { col = start_col, first = start_row }
                -- The terminator (`endmodule`, `endpackage`, ...) is a direct child.
                for sub in child:iter_children() do
                    if sub:type():match("^end") then
                        local t_row, t_col = sub:range()
                        if t_row > start_row then
                            scope.terminator, scope.terminator_col = t_row, t_col
                        end
                    end
                end
                return scope
            end
        end
    end
    return nil
end

---indentexpr for verilog/systemverilog buffers.
---@param lnum integer
---@return integer
function M.get(lnum)
    local bufnr = vim.api.nvim_get_current_buf()
    local base = base_indent(vim.bo[bufnr].filetype)
    if base < 0 then
        base = 0
    end

    local row = lnum - 1
    local scope = scope_at(bufnr, row)
    if not scope then
        return M.fallback(lnum, base)
    end

    -- The `module ...` line itself keeps its own indentation.
    if row == scope.first then
        return base
    end

    -- `endmodule` and anything after it.
    if scope.terminator then
        if row == scope.terminator then
            return scope.terminator_col
        end
        if row > scope.terminator then
            return base
        end
    end

    -- Inside the header or the body: at least one level deeper than the module.
    local floor = scope.col + vim.fn.shiftwidth()
    return base < floor and floor or base
end

-- A scope keyword at the start of a line, e.g. `module m;` or `package p;`.
local SCOPE_OPEN = {
    module = true,
    macromodule = true,
    interface = true,
    program = true,
    package = true,
    checker = true,
    primitive = true,
    config = true,
    class = true,
}
local SCOPE_CLOSE = {
    endmodule = true,
    endinterface = true,
    endprogram = true,
    endpackage = true,
    endchecker = true,
    endprimitive = true,
    endconfig = true,
    endclass = true,
}

---First word of a line, ignoring indentation.
---@param lnum integer
---@return string?
local function leading_word(lnum)
    return vim.fn.getline(lnum):match("^%s*(%a+)")
end

---Used while the enclosing scope cannot be found in the syntax tree -- an
---unfinished declaration (`module m;` with nothing after it yet) is parsed as an
---error, so the tree offers no scope node at all. Treat a line that directly
---follows a scope keyword as one level in.
---@param lnum integer
---@param base integer
---@return integer
function M.fallback(lnum, base)
    local prev = vim.fn.prevnonblank(lnum - 1)
    if prev == 0 then
        return base
    end
    if SCOPE_OPEN[leading_word(prev) or ""] and not SCOPE_CLOSE[leading_word(lnum) or ""] then
        local floor = vim.fn.indent(prev) + vim.fn.shiftwidth()
        if base < floor then
            return floor
        end
    end
    return base
end

function M.setup()
    vim.api.nvim_create_autocmd("FileType", {
        pattern = { "verilog", "systemverilog" },
        desc = "Module-aware indentation for Verilog/SystemVerilog",
        callback = function(args)
            local bufnr = args.buf
            local filetype = vim.bo[bufnr].filetype
            local fn = BASE_FN[filetype]
            if not fn or vim.fn.exists("*" .. fn) ~= 1 then
                return
            end
            -- $VIMRUNTIME/indent/*.vim is sourced by a FileType autocmd that is
            -- registered later than this one, so defer until it has run.
            vim.schedule(function()
                if vim.api.nvim_buf_is_valid(bufnr) and vim.bo[bufnr].buftype == "" then
                    vim.bo[bufnr].indentexpr = "v:lua.require'config.indent'.get(v:lnum)"
                end
            end)
        end,
    })
end

return M
