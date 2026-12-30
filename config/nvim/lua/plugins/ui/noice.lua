-- Highly experimental plugin that completely replaces the UI for messages, cmdline and the popupmenu.
return {
	"folke/noice.nvim",
	event = "VeryLazy",
	opts = {
		notify = { enabled = false }, -- 交由 snacks.notifier 统一处理并记录历史，避免抢占导致 <leader>n 查不到通知
		messages = {
			view = "mini",
			view_search = "mini", -- 避免 virtualtext 粘在代码行尾不消失；放右下角 mini 1.2s 自动淡出
		},
		lsp = {
			progress = { enabled = true },
			hover = {
				enabled = true,
				silent = true,
				opts = {
					border = "rounded",
					size = { max_width = 70, max_height = 15 },
				},
			},
			signature = {
				enabled = false, -- 改由 blink.cmp 提供更轻量的签名提示，避免 noice 解析长文档卡顿
			},
		},
		views = {
			mini = {
				timeout = 1200,
				position = { row = -2, col = "100%" },
				size = { width = "auto", height = "auto", max_height = 2 },
				border = { style = "rounded", padding = { 0, 1 } },
				win_options = {
					winblend = 0,
					winhighlight = {
						Normal = "NoiceMini",
						FloatBorder = "NoiceMiniBorder",
					},
				},
			},
		},
		routes = {
			{
				filter = {
					event = "msg_show",
					any = {
						{ find = "%d+L, %d+B" },
						{ find = "; after #%d+" },
						{ find = "; before #%d+" },
					},
				},
				view = "mini",
			},
			{
				filter = {
					event = "notify",
					any = {
						{ find = ".*information.*" },
					},
				},
				opts = { skip = true },
			},
			{
				filter = {
					event = "notify",
					kind = "error",
					any = {

						{ find = ".*-32603.*" },
						{ find = ".*-32802.*" },
					},
				},
				opts = { skip = true },
			},
			{
				filter = {
					any = {
						{ find = "get_buffers_by_client_id" },
					},
				},
				opts = { skip = true },
			},
		},
		presets = {
			bottom_search = false,
			command_palette = true,
			long_message_to_split = true,
		},
	},
    -- stylua: ignore
    keys = {
        {
            "<leader>sn", "", desc = "+Messages"
        },
        {
            "<S-Enter>",
            function() require("noice").redirect(vim.fn.getcmdline()) end,
            mode = "c",
            desc = "Redirect Cmdline"
        },
        {
            "<leader>snl",
            function() require("noice").cmd("last") end,
            desc = "Noice Last Message"
        },
        {
            "<leader>snh",
            function() require("noice").cmd("history") end,
            desc = "Noice History"
        },
        {
            "<leader>sna",
            function() require("noice").cmd("all") end,
            desc = "Noice All"
        },
        {
            "<leader>snd",
            function() require("noice").cmd("dismiss") end,
            desc = "Dismiss All"
        },
        {
            "<leader>snt",
            function() require("noice").cmd("pick") end,
            desc = "Noice Picker"
        },
        {
            "<c-f>",
            function() if not require("noice.lsp").scroll(4) then return "<c-f>" end end,
            silent = true,
            expr = true,
            desc = "Scroll Forward",
            mode = { "i", "n", "s" }
        },
        {
            "<c-b>",
            function() if not require("noice.lsp").scroll(-4) then return "<c-b>" end end,
            silent = true,
            expr = true,
            desc = "Scroll Backward",
            mode = { "i", "n", "s" }
        },
    },
	config = function(_, opts)
		-- 清洗 LSP Hover（特别是 rust-analyzer）里的隐藏 doctest `#` 行、`<br/>` 与 Markdown 徽章噪音
		local function sanitize_lsp_markdown(text)
			if type(text) ~= "string" or text == "" then
				return text
			end
			local lines = vim.split(text:gsub("\r", ""), "\n", { plain = true })
			local is_rust_hover = false
			for _, raw in ipairs(lines) do
				if raw:find("^%s*```%s*rust") then
					is_rust_hover = true
					break
				end
			end
			local out = {}
			local in_code = false
			local in_rust_doctest = false
			for _, line in ipairs(lines) do
				local fence = line:match("^%s*```(.*)$")
				if fence then
					if not in_code then
						in_code = true
						local lang = vim.trim(fence)
						if lang == "" and is_rust_hover then
							line = "```rust"
							in_rust_doctest = true
						else
							in_rust_doctest = lang == "rust" or lang == "rust,no_run" or lang == "rust,ignore"
						end
					else
						in_code = false
						in_rust_doctest = false
					end
					out[#out + 1] = line
				elseif in_code then
					if not (in_rust_doctest and (line:match("^%s*#%s") or line:match("^%s*#$"))) then
						out[#out + 1] = line
					end
				elseif not line:find("^%s*%[[^%]]+%]:%s*https?://%S+%s*$") then
					local cleaned = line
					cleaned = cleaned:gsub("<[bB][rR]%s*/?>", "")
					cleaned = cleaned:gsub("%[!%[([^%]]+)%]%b()%]%b()", "`%1`")
					cleaned = cleaned:gsub("%[!%[([^%]]+)%]%]%b()", "`%1`")
					cleaned = cleaned:gsub("!%[([^%]]*)%]%b()", "%1")
					cleaned = cleaned:gsub("%[([^%]]+)%]%b()", "%1")
					cleaned = cleaned:gsub("%[([^%]]+)%]%[[^%]]*%]", "%1")
					out[#out + 1] = cleaned
				end
			end
			return table.concat(out, "\n")
		end

		local ok_md, md = pcall(require, "noice.text.markdown")
		if ok_md and not md._editor_sanitized then
			local orig_parse = md.parse
			md.parse = function(text, parse_opts)
				return orig_parse(sanitize_lsp_markdown(text), parse_opts)
			end
			md._editor_sanitized = true
		end

		-- HACK: noice shows messages from before it was enabled,
		-- but this is not ideal when Lazy is installing plugins,
		-- so clear the messages in this case.
		if vim.o.filetype == "lazy" then
			vim.cmd([[messages clear]])
		end
		require("noice").setup(opts)
	end,
}
