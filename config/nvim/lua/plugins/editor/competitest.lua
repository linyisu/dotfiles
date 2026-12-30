-- Copy current buffer cleanly to system clipboard for OJ submission
local function yank_submission()
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	while #lines > 0 and lines[#lines]:match("^%s*$") do
		table.remove(lines)
	end
	local content = table.concat(lines, "\n") .. "\n"
	vim.fn.setreg("+", content)
	vim.fn.setreg('"', content)
	vim.notify(string.format("Copied submission (%d lines) to clipboard", #lines), vim.log.levels.INFO, { title = "CompetiTest" })
end

local function receive_oneshot(mode)
	local acm = require("utils.acm")
	acm.ensure_workspace(acm.get_lang())
	acm.sync_competitest_ext()
	pcall(require("competitest.receive").stop_receiving)
	if acm.listening then
		acm.listening = false
		pcall(function() require("lualine").refresh() end)
	end
	vim.cmd("CompetiTest receive " .. mode)
end

return {
	"xeluxee/competitest.nvim",
	dependencies = { "MunifTanjim/nui.nvim" },
	cmd = "CompetiTest",
	keys = {
		{ "<leader>or", "<cmd>CompetiTest run<cr>", desc = "CompetiTest: Run Testcases" },
		{ "<leader>oR", "<cmd>CompetiTest run_no_compile<cr>", desc = "CompetiTest: Run (No Compile)" },
		{ "<leader>ou", "<cmd>CompetiTest show_ui<cr>", desc = "CompetiTest: Show UI" },
		{ "<leader>op", function() receive_oneshot("problem") end, desc = "CompetiTest: Receive Problem" },
		{ "<leader>oc", function() receive_oneshot("contest") end, desc = "CompetiTest: Receive Contest" },
		{ "<leader>ot", function() receive_oneshot("testcases") end, desc = "CompetiTest: Receive Testcases" },
		{ "<leader>on", function() require("utils.acm").new_problem() end, desc = "ACM: New Problem" },
		{ "<leader>ol", function() require("utils.acm").select_lang() end, desc = "ACM: Select Language" },
		{ "<leader>oy", yank_submission, desc = "CompetiTest: Copy Submission" },
	},
	opts = function()
		local acm = require("utils.acm")
		return {
			local_config_file_name = ".competitest.lua",
			save_current_file = true,
			save_all_files = false,

			-- Keep source directories clean; single .testcases file per problem
			testcases_use_single_file = true,
			testcases_auto_detect_storage = true,
			testcases_single_file_format = "$(FNOEXT).testcases",
			view_output_diff = true,

			-- Fallback compile/run commands for standalone files outside ~/acm/<lang>
			compile_directory = ".",
			compile_command = {
				cpp = { exec = "g++", args = { "-std=c++23", "-O2", "-Wall", "$(FNAME)", "-o", "$(FNOEXT)" } },
				rust = { exec = "rustc", args = { "$(FNAME)", "-o", "$(FNOEXT)" } },
				go = { exec = "go", args = { "build", "-o", "$(FNOEXT)", "$(FNAME)" } },
			},
			running_directory = ".",
			run_command = {
				cpp = { exec = "./$(FNOEXT)" },
				rust = { exec = "./$(FNOEXT)" },
				go = { exec = "./$(FNOEXT)" },
				python = { exec = "python3", args = { "$(FNAME)" } },
			},

			-- Multi-language Competitive Companion routing (default: Rust -> ~/acm/rust/src/bin/<ID>.rs)
			received_files_extension = acm.get_lang().ext,
			received_problems_prompt_path = false,
			received_contests_prompt_directory = false,
			received_contests_prompt_extension = false,
			open_received_problems = true,
			open_received_contests = true,
			replace_received_testcases = false,
			template_file = acm.template_map(),
			evaluate_template_modifiers = false,
			received_problems_path = function(task, file_extension)
				local id = acm.make_problem_id(task)
				local lang = acm.get_lang(file_extension)
				if lang then
					acm.ensure_workspace(lang)
					return string.format("%s/%s.%s", lang.src_dir, id, lang.ext)
				end
				return string.format("%s/%s.%s", vim.uv.cwd(), id, file_extension)
			end,
			received_contests_directory = function(_, file_extension)
				local lang = acm.get_lang(file_extension)
				if lang then
					acm.ensure_workspace(lang)
					return lang.src_dir
				end
				return vim.uv.cwd()
			end,
			received_contests_problems_path = function(task, file_extension)
				return string.format("%s.%s", acm.make_problem_id(task), file_extension)
			end,

			-- Centered floating 4-pane grid + testcase list (rounded borders)
			floating_border = "rounded",
			floating_border_highlight = "FloatBorder",
			runner_ui = {
				interface = "popup",
				selector_show_nu = false,
				selector_show_rnu = false,
				show_nu = true,
				show_rnu = false,
				viewer = {
					width = 0.7,
					height = 0.7,
					show_nu = true,
					show_rnu = false,
					open_when_compilation_fails = true,
				},
				mappings = {
					run_again = "R",
					run_all_again = "<C-r>",
					kill = "K",
					kill_all = "<C-k>",
					view_input = { "i", "I" },
					view_output = { "a", "A" },
					view_stdout = { "O" },
					view_stderr = { "e", "E" },
					toggle_diff = { "D" },
					close = { "q", "Q" },
				},
			},
			popup_ui = {
				total_width = 0.85,
				total_height = 0.82,
				layout = {
					{ 2.6, "tc" },
					{ 4.2, {
						{ 1, "so" },
						{ 1, "si" },
					} },
					{ 4.2, {
						{ 1, "eo" },
						{ 1, "se" },
					} },
				},
			},
		}
	end,
	config = function(_, opts)
		require("competitest").setup(opts)

		local api = vim.api
		local tc_hl_ns = api.nvim_create_namespace("user_competitest_tc")

		-- Strip Snacks statuscolumn / diff foldcolumn / signcolumn padding inside CompetiTest panes
		local function tighten_ct_win(win)
			if not (win and api.nvim_win_is_valid(win)) then
				return
			end
			local buf = api.nvim_win_get_buf(win)
			if vim.bo[buf].filetype ~= "CompetiTest" then
				return
			end
			vim.wo[win].statuscolumn = ""
			vim.wo[win].signcolumn = "no"
			vim.wo[win].foldcolumn = "0"
			vim.wo[win].numberwidth = 3
		end

		local function pad_right(str, width)
			local w = vim.fn.strwidth(str)
			if w < width then
				return str .. string.rep(" ", width - w)
			end
			return str
		end

		-- Ensure testcase editor popups always float above the RunnerUI (zindex 50)
		local function raise_editor_popups()
			for _, win in ipairs(api.nvim_list_wins()) do
				if api.nvim_win_is_valid(win) then
					local name = api.nvim_buf_get_name(api.nvim_win_get_buf(win))
					if name:match("CompetiTestEditInput$") or name:match("CompetiTestEditOutput$") then
						local cfg = api.nvim_win_get_config(win)
						if cfg.relative and cfg.relative ~= "" then
							pcall(api.nvim_win_set_config, win, { zindex = 60 })
						end
						tighten_ct_win(win)
					end
				end
			end
		end

		-- Patch RunnerUI:
		-- 1) Compact Testcases columns ("0.001s") & tight gutters (numberwidth = 3, no diff foldcolumn)
		-- 2) Direct Vim-style CRUD inside Testcases pane: o (insert below), <CR> (edit), d (delete)
		local ok_ui, RunnerUI = pcall(require, "competitest.runner_ui")
		if ok_ui and not RunnerUI._user_compact_patched then
			RunnerUI._user_compact_patched = true

			local function bind_tc_crud(self)
				local tc_win = self.windows and self.windows.tc
				if not (tc_win and tc_win.bufnr and api.nvim_buf_is_valid(tc_win.bufnr)) then
					return
				end
				if vim.b[tc_win.bufnr]._user_crud_bound then
					return
				end
				vim.b[tc_win.bufnr]._user_crud_bound = true

				if tc_win.border and tc_win.border.set_text then
					pcall(function()
						tc_win.border:set_text("bottom", " o add · ↵ edit · d del ", "center")
					end)
				end

				local function current_row_data()
					if not (tc_win.winid and api.nvim_win_is_valid(tc_win.winid)) then
						return nil, nil
					end
					local row = api.nvim_win_get_cursor(tc_win.winid)[1]
					local data = self.runner and self.runner.tcdata and self.runner.tcdata[row]
					return row, data
				end

				local function current_tcnum()
					local _, data = current_row_data()
					if not data or data.tcnum == "Compile" then
						return nil
					end
					return data.tcnum
				end

				local function sorted_tc_list(tctbl)
					local keys = {}
					for k in pairs(tctbl) do
						keys[#keys + 1] = k
					end
					table.sort(keys)
					local list = {}
					for _, k in ipairs(keys) do
						list[#list + 1] = { key = k, tc = tctbl[k] }
					end
					return list
				end

				local function write_reindexed_tctbl(src_buf, old_tctbl, ordered_tcs)
					local cfg = require("competitest.config")
					local testcases = require("competitest.testcases")
					local new_tctbl = {}
					for idx, tc in ipairs(ordered_tcs) do
						new_tctbl[idx - 1] = tc
					end
					if cfg.get_buffer_config(src_buf).testcases_use_single_file then
						testcases.single_file.buf_write(src_buf, new_tctbl)
					else
						for k in pairs(old_tctbl) do
							testcases.io_files.buf_write_pair(src_buf, k, nil, nil)
						end
						for k, tc in pairs(new_tctbl) do
							testcases.io_files.buf_write_pair(src_buf, k, tc.input, tc.output)
						end
					end
					return new_tctbl
				end

				local function reload_runner(focus_tcnum)
					local src_buf = self.runner and self.runner.bufnr
					if not (src_buf and api.nvim_buf_is_valid(src_buf)) then
						return
					end
					local testcases = require("competitest.testcases")
					local tctbl = testcases.buf_get_testcases(src_buf)
					if next(tctbl) == nil then
						self:hide_ui()
						vim.notify("All testcases deleted", vim.log.levels.INFO, { title = "CompetiTest" })
						return
					end
					local first = self.runner.tcdata and self.runner.tcdata[1]
					local need_compile = first and first.tcnum == "Compile" and first.exit_code ~= 0
					self.runner:kill_all_processes()
					self.runner:run_testcases(tctbl, need_compile)
					self:show_ui()

					vim.schedule(function()
						if not (tc_win.winid and api.nvim_win_is_valid(tc_win.winid)) then
							return
						end
						local target_row = 1
						if focus_tcnum ~= nil then
							for idx, item in ipairs(self.runner.tcdata or {}) do
								if item.tcnum == focus_tcnum then
									target_row = idx
									break
								end
							end
						end
						local max_row = math.max(1, #(self.runner.tcdata or {}))
						api.nvim_win_set_cursor(tc_win.winid, { math.min(target_row, max_row), 0 })
						self.update_testcase = math.min(target_row, max_row)
						self.update_details = true
						self:update_ui()
					end)
				end

				local function insert_tc_below()
					local src_buf = self.runner and self.runner.bufnr
					if not (src_buf and api.nvim_buf_is_valid(src_buf)) then
						return
					end
					local testcases = require("competitest.testcases")
					local widgets = require("competitest.widgets")
					local tctbl = testcases.buf_get_testcases(src_buf)
					local list = sorted_tc_list(tctbl)

					local _, data = current_row_data()
					local insert_pos = #list + 1
					if data and data.tcnum == "Compile" then
						insert_pos = 1
					elseif data and type(data.tcnum) == "number" then
						for i, item in ipairs(list) do
							if item.key == data.tcnum then
								insert_pos = i + 1
								break
							end
						end
					end
					local new_tcnum = insert_pos - 1

					local function save_tc(tc)
						local latest = testcases.buf_get_testcases(src_buf)
						local cur_list = sorted_tc_list(latest)
						local ordered = {}
						for _, item in ipairs(cur_list) do
							ordered[#ordered + 1] = item.tc
						end
						local pos = math.min(insert_pos, #ordered + 1)
						table.insert(ordered, pos, tc)
						write_reindexed_tctbl(src_buf, latest, ordered)
						vim.schedule(function()
							reload_runner(pos - 1)
						end)
					end

					widgets.editor(src_buf, new_tcnum, "", "", save_tc, tc_win.winid)
					raise_editor_popups()
				end

				local function edit_current_tc()
					local src_buf = self.runner and self.runner.bufnr
					if not (src_buf and api.nvim_buf_is_valid(src_buf)) then
						return
					end
					local tcnum = current_tcnum()
					if tcnum == nil then
						vim.notify("Move cursor to a TC row to edit", vim.log.levels.INFO, { title = "CompetiTest" })
						return
					end
					local cfg = require("competitest.config")
					local testcases = require("competitest.testcases")
					local widgets = require("competitest.widgets")
					local tctbl = testcases.buf_get_testcases(src_buf)
					tctbl[tcnum] = tctbl[tcnum] or { input = "", output = "" }

					local function save_tc(tc)
						if cfg.get_buffer_config(src_buf).testcases_use_single_file then
							tctbl[tcnum] = tc
							testcases.single_file.buf_write(src_buf, tctbl)
						else
							testcases.io_files.buf_write_pair(src_buf, tcnum, tc.input, tc.output)
						end
						vim.schedule(function()
							reload_runner(tcnum)
						end)
					end

					widgets.editor(src_buf, tcnum, tctbl[tcnum].input, tctbl[tcnum].output, save_tc, tc_win.winid)
					raise_editor_popups()
				end

				local function delete_current_tc()
					local src_buf = self.runner and self.runner.bufnr
					if not (src_buf and api.nvim_buf_is_valid(src_buf)) then
						return
					end
					local tcnum = current_tcnum()
					if tcnum == nil then
						vim.notify("Move cursor to a TC row to delete", vim.log.levels.INFO, { title = "CompetiTest" })
						return
					end
					local choice = vim.fn.confirm("Delete Testcase " .. tcnum .. "?", "&Yes\n&No", 1)
					if choice ~= 1 then
						return
					end
					local testcases = require("competitest.testcases")
					local tctbl = testcases.buf_get_testcases(src_buf)
					local ordered = {}
					local removed_idx = 0
					for _, item in ipairs(sorted_tc_list(tctbl)) do
						if item.key == tcnum then
							removed_idx = #ordered
						else
							ordered[#ordered + 1] = item.tc
						end
					end
					write_reindexed_tctbl(src_buf, tctbl, ordered)
					local next_focus = #ordered > 0 and math.min(removed_idx, #ordered - 1) or nil
					reload_runner(next_focus)
				end

				tc_win:map("n", "o", insert_tc_below, { noremap = true, desc = "Insert Testcase Below" })
				tc_win:map("n", "<CR>", edit_current_tc, { noremap = true, desc = "Edit Testcase" })
				tc_win:map("n", "d", delete_current_tc, { noremap = true, desc = "Delete Testcase" })
			end

			local orig_toggle_diff = RunnerUI.toggle_diff_view
			RunnerUI.toggle_diff_view = function(self, ...)
				orig_toggle_diff(self, ...)
				for _, w in pairs(self.windows or {}) do
					if w and w.winid then
						tighten_ct_win(w.winid)
					end
				end
			end

			local orig_show_ui = RunnerUI.show_ui
			RunnerUI.show_ui = function(self, ...)
				orig_show_ui(self, ...)
				bind_tc_crud(self)
				for _, w in pairs(self.windows or {}) do
					if w and w.winid then
						tighten_ct_win(w.winid)
					end
				end
			end

			local orig_update_ui = RunnerUI.update_ui
			RunnerUI.update_ui = function(self, ...)
				orig_update_ui(self, ...)
				vim.schedule(function()
					if not self.ui_visible or not self.runner or next(self.runner.tcdata) == nil then
						return
					end
					for _, w in pairs(self.windows or {}) do
						if w and w.winid then
							tighten_ct_win(w.winid)
						end
					end

					local tc_win = self.windows and self.windows.tc
					if not (tc_win and tc_win.bufnr and api.nvim_buf_is_valid(tc_win.bufnr)) then
						return
					end

					local rows = {}
					local max_hdr, max_status = 4, 4
					for _, data in ipairs(self.runner.tcdata) do
						local hdr = data.tcnum == "Compile" and "Compile" or ("TC " .. tostring(data.tcnum))
						local st = data.status or ""
						local tm = (data.time and data.time ~= -1) and string.format("%.3fs", data.time / 1000) or ""
						max_hdr = math.max(max_hdr, vim.fn.strwidth(hdr))
						max_status = math.max(max_status, vim.fn.strwidth(st))
						rows[#rows + 1] = { hdr = hdr, st = st, tm = tm, hl = data.hlgroup }
					end

					local col_hdr = max_hdr + 1
					local col_st = max_status + 1
					local lines = {}
					for _, r in ipairs(rows) do
						lines[#lines + 1] = pad_right(r.hdr, col_hdr) .. pad_right(r.st, col_st) .. r.tm
					end

					local bufnr = tc_win.bufnr
					vim.bo[bufnr].modifiable = true
					api.nvim_buf_clear_namespace(bufnr, -1, 0, -1)
					api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
					for idx, r in ipairs(rows) do
						if r.hl and r.st ~= "" then
							api.nvim_buf_set_extmark(bufnr, tc_hl_ns, idx - 1, col_hdr, {
								end_col = col_hdr + #r.st,
								hl_group = r.hl,
							})
						end
					end
					vim.bo[bufnr].modifiable = false
				end)
			end
		end

		local group = api.nvim_create_augroup("CompetiTestCompactUI", { clear = true })
		api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
			group = group,
			callback = function()
				if vim.bo.filetype == "CompetiTest" then
					tighten_ct_win(api.nvim_get_current_win())
				end
			end,
		})
	end,
}
