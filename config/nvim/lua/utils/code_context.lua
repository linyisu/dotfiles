local M = {}

local MAX_LEN = 38

local SKIP_FT = {
	snacks_dashboard = true,
	snacks_picker_list = true,
	snacks_picker_input = true,
	snacks_terminal = true,
	["jj-bond"] = true,
	help = true,
	qf = true,
	lazy = true,
	noice = true,
}

-- 各类语言的常见作用域节点 -> 图标
local NODE_ICONS = {
	-- Rust
	function_item = "󰊕 ",
	struct_item = "󰠱 ",
	enum_item = " ",
	trait_item = " ",
	impl_item = "󰌗 ",
	mod_item = "󰏗 ",
	-- Lua / JS / TS / Go / Python / C / C++
	function_declaration = "󰊕 ",
	function_definition = "󰊕 ",
	method_declaration = "󰆧 ",
	method_definition = "󰆧 ",
	class_declaration = "󰠱 ",
	class_definition = "󰠱 ",
	class_specifier = "󰠱 ",
	struct_specifier = "󰠱 ",
	enum_specifier = " ",
	interface_declaration = " ",
	type_alias_declaration = " ",
	type_spec = "󰠱 ",
	namespace_definition = "󰏗 ",
}

---@param node TSNode
---@param buf number
---@return string|nil
local function node_text(node, buf)
	local ok, txt = pcall(vim.treesitter.get_node_text, node, buf)
	if not ok or not txt then
		return nil
	end
	return vim.trim((txt:gsub("%s+", " ")))
end

---@param node TSNode
---@param buf number
---@return string|nil
local function extract_name(node, buf)
	local ntype = node:type()

	-- Rust impl: 优先取 type（如 `impl Default for AppConfig` -> `AppConfig`）
	if ntype == "impl_item" then
		local type_nodes = node:field("type")
		if type_nodes and type_nodes[1] then
			return node_text(type_nodes[1], buf)
		end
	end

	-- 通用 name 字段（Rust / Lua / Python / Go / JS / TS 等绝大多数节点都带 name 字段）
	local name_nodes = node:field("name")
	if name_nodes and name_nodes[1] then
		return node_text(name_nodes[1], buf)
	end

	-- C / C++ function_definition: declarator -> declarator
	if ntype == "function_definition" then
		local decl = node:field("declarator")
		local cur = decl and decl[1]
		while cur do
			local ct = cur:type()
			if ct == "identifier" or ct == "field_identifier" or ct == "qualified_identifier" then
				return node_text(cur, buf)
			end
			local inner = cur:field("declarator")
			cur = inner and inner[1]
		end
	end

	-- 兜底：找第一个 identifier / type_identifier 子节点
	for child in node:iter_children() do
		local ct = child:type()
		if ct == "identifier" or ct == "type_identifier" or ct == "dot_index_expression" or ct == "method_index_expression" then
			return node_text(child, buf)
		end
	end

	return nil
end

--- 返回当前光标所在的外层函数 / 结构体 / 类上下文（最多显示两层，如 `󰌗 AppConfig › 󰊕 default`）
---@return string
function M.get()
	local buf = vim.api.nvim_get_current_buf()
	if SKIP_FT[vim.bo[buf].filetype] or vim.bo[buf].buftype ~= "" then
		return ""
	end

	local ok, node = pcall(vim.treesitter.get_node, { bufnr = buf })
	if not ok or not node then
		return ""
	end

	local parts = {}
	local cur = node
	while cur do
		local ntype = cur:type()
		local icon = NODE_ICONS[ntype]
		local name = nil

		if icon then
			name = extract_name(cur, buf)
		elseif ntype == "function_definition" or ntype == "arrow_function" then
			-- 匿名函数赋值给变量（如 `local foo = function()` 或 `const foo = () => {}`）
			local parent = cur:parent()
			if parent and (parent:type() == "variable_declarator" or parent:type() == "assignment_statement") then
				icon = "󰊕 "
				name = extract_name(parent, buf)
			end
		end

		if icon and name and name ~= "" then
			table.insert(parts, 1, icon .. name)
			if #parts >= 2 then
				break
			end
		end
		cur = cur:parent()
	end

	if #parts == 0 then
		return ""
	end

	local res = table.concat(parts, " › ")
	if vim.fn.strdisplaywidth(res) > MAX_LEN then
		res = vim.fn.strcharpart(res, 0, MAX_LEN - 1) .. "…"
	end
	return res
end

return M
