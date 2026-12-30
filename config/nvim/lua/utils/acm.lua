local M = {}

M.root = vim.fs.normalize(vim.fn.expand("~/acm"))
M.default_lang = "rust"
M.current_lang = M.default_lang
M.listening = false

M.lang_order = { "rust", "cpp", "python", "go" }

M.langs = {
	rust = {
		id = "rust",
		name = "Rust (Cargo bin)",
		icon = "",
		ext = "rs",
		dir = M.root .. "/rust",
		src_dir = M.root .. "/rust/src/bin",
		testcases_dir = M.root .. "/rust/testcases",
		template = M.root .. "/rust/template.rs",
		local_config = [[-- Project-local CompetiTest config for ~/acm/rust (Cargo bin targets under src/bin/<ID>.rs)
return {
	testcases_directory = "../../testcases",
	testcases_use_single_file = true,
	testcases_single_file_format = "$(FNOEXT).testcases",
	compile_directory = "../..",
	compile_command = {
		rust = {
			exec = "cargo",
			args = { "build", "--quiet", "--bin", "$(FNOEXT)" },
		},
	},
	running_directory = "../..",
	run_command = {
		rust = {
			exec = "./target/debug/$(FNOEXT)",
		},
	},
}
]],
		default_template = [[use std::io::{self, Read};

fn solve(input: &str) -> String {
    let _ = input;
    String::new()
}

fn main() {
    let mut input = String::new();
    io::stdin().read_to_string(&mut input).unwrap();
    print!("{}", solve(&input));
}
]],
	},
	cpp = {
		id = "cpp",
		name = "C++ (g++ C++23)",
		icon = "",
		ext = "cpp",
		dir = M.root .. "/cpp",
		src_dir = M.root .. "/cpp/src",
		build_dir = M.root .. "/cpp/build",
		testcases_dir = M.root .. "/cpp/testcases",
		template = M.root .. "/cpp/template.cpp",
		local_config = [[-- Project-local CompetiTest config for ~/acm/cpp
return {
	testcases_directory = "../testcases",
	testcases_use_single_file = true,
	testcases_single_file_format = "$(FNOEXT).testcases",
	compile_directory = ".",
	compile_command = {
		cpp = {
			exec = "g++",
			args = { "-std=c++23", "-O2", "-Wall", "-Wextra", "$(FNAME)", "-o", "../build/$(FNOEXT)" },
		},
	},
	running_directory = ".",
	run_command = {
		cpp = {
			exec = "../build/$(FNOEXT)",
		},
	},
}
]],
		default_template = [[#include <bits/stdc++.h>
using namespace std;

int main() {
    ios::sync_with_stdio(false);
    cin.tie(nullptr);

    return 0;
}
]],
	},
	python = {
		id = "python",
		name = "Python 3",
		icon = "",
		ext = "py",
		dir = M.root .. "/python",
		src_dir = M.root .. "/python/src",
		testcases_dir = M.root .. "/python/testcases",
		template = M.root .. "/python/template.py",
		local_config = [[-- Project-local CompetiTest config for ~/acm/python
return {
	testcases_directory = "../testcases",
	testcases_use_single_file = true,
	testcases_single_file_format = "$(FNOEXT).testcases",
	running_directory = ".",
	run_command = {
		python = {
			exec = "python3",
			args = { "$(FNAME)" },
		},
	},
}
]],
		default_template = [[import sys


def solve() -> None:
    data = sys.stdin.read().split()
    _ = data


if __name__ == "__main__":
    solve()
]],
	},
	go = {
		id = "go",
		name = "Go",
		icon = "",
		ext = "go",
		dir = M.root .. "/go",
		src_dir = M.root .. "/go/src",
		build_dir = M.root .. "/go/build",
		testcases_dir = M.root .. "/go/testcases",
		template = M.root .. "/go/template.go",
		local_config = [[-- Project-local CompetiTest config for ~/acm/go
return {
	testcases_directory = "../testcases",
	testcases_use_single_file = true,
	testcases_single_file_format = "$(FNOEXT).testcases",
	compile_directory = ".",
	compile_command = {
		go = {
			exec = "go",
			args = { "build", "-o", "../build/$(FNOEXT)", "$(FNAME)" },
		},
	},
	running_directory = ".",
	run_command = {
		go = {
			exec = "../build/$(FNOEXT)",
		},
	},
}
]],
		default_template = [[package main

import (
	"bufio"
	"fmt"
	"os"
)

func main() {
	in := bufio.NewReader(os.Stdin)
	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()
	_, _ = in, fmt.Sprint
}
]],
	},
}

local reserved_bins = {
	acm = true,
	build = true,
	deps = true,
	examples = true,
	incremental = true,
}

local function write_if_missing(path, content)
	if vim.uv.fs_stat(path) then
		return
	end
	vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
	local f = io.open(path, "w")
	if f then
		f:write(content)
		f:close()
	end
end

function M.get_lang(id_or_ext)
	if not id_or_ext then
		return M.langs[M.current_lang] or M.langs[M.default_lang]
	end
	if M.langs[id_or_ext] then
		return M.langs[id_or_ext]
	end
	for _, lang in pairs(M.langs) do
		if lang.ext == id_or_ext then
			return lang
		end
	end
	return nil
end

function M.template_map()
	local map = {}
	for _, lang in pairs(M.langs) do
		map[lang.ext] = lang.template
	end
	return map
end

function M.ensure_workspace(lang)
	lang = lang or M.get_lang()
	vim.fn.mkdir(lang.src_dir, "p")
	vim.fn.mkdir(lang.testcases_dir, "p")
	if lang.build_dir then
		vim.fn.mkdir(lang.build_dir, "p")
	end
	write_if_missing(lang.dir .. "/.competitest.lua", lang.local_config)
	write_if_missing(lang.template, lang.default_template)
	if lang.id == "go" then
		write_if_missing(lang.dir .. "/go.mod", "module acm\n\ngo 1.22\n")
	end
end

function M.sanitize_id(raw)
	local s = (raw or ""):gsub("[^%w_%-]", "_"):gsub("_+", "_"):gsub("^[%_%-]+", ""):gsub("[_%-]+$", "")
	if s == "" then
		s = "P_" .. os.date("%Y%m%d_%H%M%S")
	end
	if reserved_bins[s] then
		s = "P_" .. s
	end
	return s
end

-- Extract a clean, valid filename ID from Competitive Companion task metadata
function M.make_problem_id(task)
	local url = task and task.url or ""
	local name = task and task.name or ""

	local luogu = url:match("luogu%.com%.cn/problem/([%w_%-]+)")
	if luogu then
		return M.sanitize_id(luogu)
	end

	local cf_kind, cf_cid, cf_idx = url:match("codeforces%.com/(contest)/?(%d+)/problem/([%w]+)")
	if not cf_cid then
		cf_kind, cf_cid, cf_idx = url:match("codeforces%.com/(gym)/(%d+)/problem/([%w]+)")
	end
	if not cf_cid then
		cf_cid, cf_idx = url:match("codeforces%.com/problemset/problem/(%d+)/([%w]+)")
		cf_kind = cf_cid and "contest" or nil
	end
	if cf_cid and cf_idx then
		local prefix = cf_kind == "gym" and "GYM" or "CF"
		return M.sanitize_id(prefix .. cf_cid .. cf_idx)
	end

	local at_task = url:match("atcoder%.jp/contests/[%w_%-]+/tasks/([%w_%-]+)")
	if at_task then
		return M.sanitize_id(at_task)
	end

	local nc_cid, nc_idx = url:match("nowcoder%.com/acm/contest/(%d+)/([%w]+)")
	if nc_cid and nc_idx then
		return M.sanitize_id("NC" .. nc_cid .. "_" .. nc_idx)
	end
	local nc_pid = url:match("nowcoder%.com/acm/problem/(%d+)")
	if nc_pid then
		return M.sanitize_id("NC" .. nc_pid)
	end

	local cses = url:match("cses%.fi/problemset/task/(%d+)")
	if cses then
		return M.sanitize_id("CSES_" .. cses)
	end

	local from_name = name:gsub("[^%w_%-]", "_"):gsub("_+", "_"):gsub("^[%_%-]+", ""):gsub("[_%-]+$", "")
	if from_name ~= "" then
		return M.sanitize_id(from_name)
	end
	local tail = url:gsub("[?#].*$", ""):gsub("/+$", ""):match("([^/]+)$")
	return M.sanitize_id(tail)
end

function M.sync_competitest_ext()
	local ok, cfg = pcall(require, "competitest.config")
	if ok and cfg.current_setup then
		cfg.current_setup.received_files_extension = M.get_lang().ext
	end
end

local function refresh_statusline()
	local ok, lualine = pcall(require, "lualine")
	if ok then
		lualine.refresh()
	end
end

function M.set_listening(enable)
	local ok_lazy, lazy = pcall(require, "lazy")
	if ok_lazy and enable then
		lazy.load({ plugins = { "competitest.nvim" } })
	end
	local ok_recv, receive = pcall(require, "competitest.receive")
	local ok_cfg, cfg_mod = pcall(require, "competitest.config")
	if not (ok_recv and ok_cfg and cfg_mod.current_setup) then
		M.listening = false
		return
	end

	if enable then
		M.ensure_workspace(M.get_lang())
		M.sync_competitest_ext()
		receive.stop_receiving()
		local err = receive.start_receiving(
			"persistently",
			cfg_mod.current_setup.companion_port,
			false,
			true,
			nil,
			cfg_mod.current_setup
		)
		if err then
			M.listening = false
			vim.notify("ACM listener failed: " .. err, vim.log.levels.ERROR, { title = "ACM" })
		else
			M.listening = true
			local lang = M.get_lang()
			vim.notify(
				string.format("ACM Mode ON (%s %s · port %d)", lang.icon, lang.name, cfg_mod.current_setup.companion_port),
				vim.log.levels.INFO,
				{ title = "ACM" }
			)
		end
	else
		receive.stop_receiving()
		M.listening = false
		vim.notify("ACM Mode OFF (listener stopped)", vim.log.levels.INFO, { title = "ACM" })
	end
	refresh_statusline()
end

function M.set_lang(lang_id)
	local lang = M.langs[lang_id]
	if not lang then
		return
	end
	M.current_lang = lang.id
	M.ensure_workspace(lang)
	M.sync_competitest_ext()
	if M.listening then
		-- Restart persistent listener so its captured config uses the new extension
		M.set_listening(true)
	else
		vim.notify(string.format("ACM language: %s %s", lang.icon, lang.name), vim.log.levels.INFO, { title = "ACM" })
		refresh_statusline()
	end
end

function M.select_lang()
	local items = {}
	for _, id in ipairs(M.lang_order) do
		items[#items + 1] = M.langs[id]
	end
	vim.ui.select(items, {
		prompt = "ACM Language",
		format_item = function(item)
			local mark = item.id == M.current_lang and "  (current)" or ""
			return string.format("%s  %s%s", item.icon, item.name, mark)
		end,
	}, function(choice)
		if choice then
			M.set_lang(choice.id)
		end
	end)
end

-- Create & open a new problem file directly using the current ACM language template (no external CLI required)
function M.new_problem()
	local lang = M.get_lang()
	vim.ui.input({ prompt = string.format("New %s Problem ID (e.g. P1001, CF1980A): ", lang.name) }, function(input)
		if not input then
			return
		end
		local trimmed = vim.trim(input)
		if trimmed == "" then
			return
		end
		local id = M.sanitize_id(trimmed)
		M.ensure_workspace(lang)
		local target = string.format("%s/%s.%s", lang.src_dir, id, lang.ext)
		if vim.uv.fs_stat(target) then
			vim.cmd.edit(vim.fn.fnameescape(target))
			vim.notify("Opened existing problem: " .. id, vim.log.levels.INFO, { title = "ACM" })
			return
		end
		if vim.uv.fs_stat(lang.template) then
			vim.uv.fs_copyfile(lang.template, target)
		else
			write_if_missing(target, lang.default_template)
		end
		vim.cmd.edit(vim.fn.fnameescape(target))
		vim.notify(string.format("Created %s.%s (%s)", id, lang.ext, lang.id), vim.log.levels.INFO, { title = "ACM" })
	end)
end

function M.status()
	if not M.listening then
		return ""
	end
	local lang = M.get_lang()
	return string.format("󰙨 ACM · %s", lang.ext)
end

return M
