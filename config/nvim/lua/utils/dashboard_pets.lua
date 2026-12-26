local M = {}

local STAGE_H = 5 -- 行1: 气泡  行2: 跳跃缓冲  行3-5: 3行迷你像素精灵 + 地面光点
local SPRITE_W = 6
local TICK_MS = 180

local NS = vim.api.nvim_create_namespace("dashboard_pets")

-- =============================================================================
-- 1. 调色板与迷你 6x6（6列 x 3行半块）像素精灵（朝右，朝左自动镜像）
-- =============================================================================
local PALETTE = {
	-- 赛博小黑猫
	B = "#292e42", -- 深蓝黑毛
	H = "#565f89", -- 月光高光边
	C = "#bb9af7", -- 霓虹紫项圈
	G = "#7dcfff", -- 发光青铃铛
	-- 霓虹小狐狸
	F = "#7aa2f7", -- 晴空蓝毛
	V = "#bb9af7", -- 霓虹紫尾/耳尖
	L = "#c0caf5", -- 银白尾尖/胸毛
	K = "#3d59a1", -- 深蓝小爪
	-- 共用五官
	E = "#7dcfff", -- 发光青眸
	P = "#f7768e", -- 樱粉耳内/饰品
}

local SPRITES = {
	cat = {
		walk1 = {
			"..P.P.",
			"H.BBBB",
			"B.BEBE",
			".BBGBB",
			".BBBBB",
			".B...B",
		},
		walk2 = {
			"..P.P.",
			".HBBBB",
			"B.BEBE",
			".BBCGB",
			".BBBBB",
			"..B.B.",
		},
		sit = {
			"..P.P.",
			"..BBBB",
			"H.BEBE",
			"B.BCGB",
			".BBBBB",
			"..BBBB",
		},
		sleep = {
			"......",
			"......",
			"..P.P.",
			"HBBBB.",
			"BBGBBB",
			".BBBB.",
		},
	},
	fox = {
		walk1 = {
			"..P.P.",
			"V.VFFV",
			"LVFEFE",
			".VFLPF",
			"..FFFF",
			".K...K",
		},
		walk2 = {
			"..P.P.",
			"VVVFFV",
			"LVFEFE",
			".VFLPF",
			"..FFFF",
			"..K.K.",
		},
		sit = {
			"..P.P.",
			"..VFFV",
			"VVFEFE",
			"LVFLPF",
			".VFFFF",
			"..KFFK",
		},
		sleep = {
			"......",
			"......",
			"..P.P.",
			"VVVFF.",
			"LVFFLF",
			".VFFF.",
		},
	},
}

local hl_cache = {}
local function get_hl(fg, bg, bold)
	if not fg and not bg then
		return nil
	end
	local key = (fg or "N") .. "_" .. (bg or "N") .. (bold and "_B" or "")
	local name = hl_cache[key]
	if not name then
		name = "DashPet_" .. key:gsub("#", "")
		vim.api.nvim_set_hl(0, name, {
			fg = fg or "NONE",
			bg = bg or "NONE",
			bold = bold or false,
		})
		hl_cache[key] = name
	end
	return name
end

local function blit_sprite(canvas, stage_w, grid, ox, base_row, facing_left)
	for pr = 1, 6, 2 do
		local tr = base_row + math.floor((pr - 1) / 2)
		if tr >= 1 and tr <= STAGE_H then
			local row_top = grid[pr]
			local row_bot = grid[pr + 1]
			for px = 1, SPRITE_W do
				local sx = facing_left and (SPRITE_W - px + 1) or px
				local c1 = row_top:sub(sx, sx)
				local c2 = row_bot:sub(sx, sx)
				local f1 = c1 ~= "." and PALETTE[c1] or nil
				local f2 = c2 ~= "." and PALETTE[c2] or nil
				local cx = ox + px - 1
				if cx >= 1 and cx <= stage_w and (f1 or f2) then
					if f1 and f2 then
						if f1 == f2 then
							canvas[tr][cx] = { "█", f1, nil }
						else
							canvas[tr][cx] = { "▀", f1, f2 }
						end
					elseif f1 then
						canvas[tr][cx] = { "▀", f1, nil }
					else
						canvas[tr][cx] = { "▄", f2, nil }
					end
				end
			end
		end
	end
end

local function put_text(canvas, stage_w, row, col, text, fg, bold)
	if row < 1 or row > STAGE_H then
		return
	end
	local n = vim.fn.strchars(text)
	for i = 0, n - 1 do
		local cx = col + i
		if cx >= 1 and cx <= stage_w then
			canvas[row][cx] = { vim.fn.strcharpart(text, i, 1), fg, nil, bold }
		end
	end
end

-- =============================================================================
-- 2. 全宽底部宠物世界与双宠/点击互动
-- =============================================================================
local function create_world(stage_w)
	math.randomseed(os.time() + vim.fn.getpid() + math.floor((vim.uv or vim.loop).hrtime() % 100000))
	local w = math.max(24, stage_w or 80)
	return {
		width = w,
		tick = 0,
		interact_cd = 15,
		laser = nil, -- { x, ttl }
		pets = {
			cat = {
				kind = "cat",
				x = math.max(2, math.floor(w * 0.25)),
				dir = 1,
				state = "walk",
				timer = 24,
				hop = 0,
				bubble = nil,
				bubble_fg = "#f7768e",
				bubble_ttl = 0,
			},
			fox = {
				kind = "fox",
				x = math.min(w - SPRITE_W - 2, math.floor(w * 0.72)),
				dir = -1,
				state = "walk",
				timer = 28,
				hop = 0,
				bubble = nil,
				bubble_fg = "#7dcfff",
				bubble_ttl = 0,
			},
		},
	}
end

local function set_bubble(pet, text, fg, ttl)
	pet.bubble = text
	pet.bubble_fg = fg or "#f7768e"
	pet.bubble_ttl = ttl or 8
end

local function clamp_x(w, x)
	return math.max(2, math.min(math.max(2, w.width - SPRITE_W - 1), x))
end

local function step_world(w)
	w.tick = w.tick + 1
	if w.interact_cd > 0 then
		w.interact_cd = w.interact_cd - 1
	end

	local cat, fox = w.pets.cat, w.pets.fox
	cat.x = clamp_x(w, cat.x)
	fox.x = clamp_x(w, fox.x)

	if w.laser then
		w.laser.ttl = w.laser.ttl - 1
		if w.laser.ttl <= 0 then
			w.laser = nil
		end
	end

	-- 1. 响应鼠标点击光点（两只一起加速冲过去追！）
	if w.laser then
		local tx = math.max(2, math.min(w.width - 2, w.laser.x))
		local reached = false
		for _, pet in ipairs({ cat, fox }) do
			if pet.state == "sleep" then
				pet.state = "walk"
				pet.hop = 2
				set_bubble(pet, "!", "#e0af68", 5)
			end
			local center = pet.x + math.floor(SPRITE_W / 2)
			local diff = tx - center
			if math.abs(diff) <= 3 then
				reached = true
				pet.state = "play"
				pet.timer = 10
				pet.hop = 3
				set_bubble(pet, "✦ ♥", "#f7768e", 10)
			else
				pet.state = "chase"
				pet.dir = diff > 0 and 1 or -1
				local step = math.min(3, math.abs(diff))
				pet.x = clamp_x(w, pet.x + pet.dir * step)
			end
		end
		if reached then
			for _, pet in ipairs({ cat, fox }) do
				if pet.state ~= "play" then
					pet.state = "play"
					pet.timer = 8
					pet.hop = 2
					set_bubble(pet, "♥", "#f7768e", 8)
				end
			end
			w.laser = nil
			w.interact_cd = 18
		end
	else
		-- 2. 双宠自然互动
		local dist = math.abs((cat.x + 3) - (fox.x + 3))
		if w.interact_cd == 0 and dist <= 9 then
			if cat.state == "sleep" and fox.state ~= "sleep" then
				fox.dir = cat.x > fox.x and 1 or -1
				fox.state, fox.timer = "play", 10
				set_bubble(fox, "?", "#7dcfff", 6)
				cat.state, cat.timer, cat.dir, cat.hop = "play", 10, -fox.dir, 3
				set_bubble(cat, "! ♥", "#f7768e", 9)
				w.interact_cd = 32
			elseif fox.state == "sleep" and cat.state ~= "sleep" then
				cat.dir = fox.x > cat.x and 1 or -1
				cat.state, cat.timer = "play", 10
				set_bubble(cat, "?", "#bb9af7", 6)
				fox.state, fox.timer, fox.dir, fox.hop = "play", 10, -cat.dir, 3
				set_bubble(fox, "! ♥", "#f7768e", 9)
				w.interact_cd = 32
			elseif cat.state ~= "sleep" and fox.state ~= "sleep" then
				local cat_left = cat.x <= fox.x
				cat.dir = cat_left and 1 or -1
				fox.dir = cat_left and -1 or 1
				cat.state, fox.state = "play", "play"
				cat.timer, fox.timer = 11, 11
				cat.hop, fox.hop = 3, 2
				local pair = math.random(1, 3)
				if pair == 1 then
					set_bubble(cat, "♥", "#f7768e", 10)
					set_bubble(fox, "♥", "#f7768e", 10)
				elseif pair == 2 then
					set_bubble(cat, "♪", "#7dcfff", 10)
					set_bubble(fox, "✦", "#bb9af7", 10)
				else
					set_bubble(cat, "~", "#9ece6a", 10)
					set_bubble(fox, "♪", "#e0af68", 10)
				end
				w.interact_cd = 34
			end
		end

		-- 3. 全宽自由漫步 / 坐下 / 打盹
		local max_x = math.max(2, w.width - SPRITE_W - 1)
		for _, pet in ipairs({ cat, fox }) do
			pet.timer = pet.timer - 1
			if pet.state == "walk" then
				local speed = (pet.kind == "fox" and w.tick % 3 == 0) and 2 or 1
				local nx = pet.x + pet.dir * speed
				if nx <= 2 then
					pet.dir = 1
					nx = 2
				elseif nx >= max_x then
					pet.dir = -1
					nx = max_x
				end
				pet.x = nx
				if pet.timer <= 0 then
					local roll = math.random(1, 10)
					if roll <= 5 then
						pet.dir = -pet.dir
						pet.timer = math.random(18, 40)
					elseif roll <= 8 then
						pet.state = "sit"
						pet.timer = math.random(8, 16)
					else
						pet.state = "sleep"
						pet.timer = math.random(20, 34)
						set_bubble(pet, "zZ", "#737aa2", 16)
					end
				end
			elseif pet.state == "sit" then
				if pet.timer <= 0 then
					pet.state = "walk"
					pet.dir = math.random() < 0.5 and -1 or 1
					pet.timer = math.random(20, 42)
				end
			elseif pet.state == "play" then
				if pet.timer == 6 then
					pet.hop = 2
				end
				if pet.timer <= 0 then
					pet.state = "walk"
					pet.dir = -pet.dir
					pet.timer = math.random(20, 38)
				end
			elseif pet.state == "sleep" then
				if w.tick % 6 == 0 then
					set_bubble(pet, (w.tick % 12 == 0) and "zZ" or "Zz", "#737aa2", 6)
				end
				if pet.timer <= 0 then
					pet.state = "sit"
					pet.timer = 6
					set_bubble(pet, "~", "#7dcfff", 5)
				end
			else
				pet.state = "walk"
				pet.timer = 20
			end
		end
	end

	for _, pet in ipairs({ cat, fox }) do
		if pet.hop > 0 then
			pet.hop = pet.hop - 1
		end
		if pet.bubble_ttl > 0 then
			pet.bubble_ttl = pet.bubble_ttl - 1
			if pet.bubble_ttl == 0 then
				pet.bubble = nil
			end
		end
	end
end

-- =============================================================================
-- 3. 贴底全宽透明浮层（锚定在 Dashboard 窗口最底部，零滚动影响）
-- =============================================================================
local entries = {}

local function close_strip(entry)
	if not entry then
		return
	end
	if entry.timer then
		if not entry.timer:is_closing() then
			entry.timer:stop()
			entry.timer:close()
		end
		entry.timer = nil
	end
	if entry.float_win and vim.api.nvim_win_is_valid(entry.float_win) then
		pcall(vim.api.nvim_win_close, entry.float_win, true)
	end
	entry.float_win = nil
	if entry.float_buf and vim.api.nvim_buf_is_valid(entry.float_buf) then
		pcall(vim.api.nvim_buf_delete, entry.float_buf, { force = true })
	end
	entry.float_buf = nil
end

local function ensure_strip_window(dash_buf, entry)
	local dash_win = vim.fn.bufwinid(dash_buf)
	if dash_win == -1 or not vim.api.nvim_win_is_valid(dash_win) then
		if entry.float_win and vim.api.nvim_win_is_valid(entry.float_win) then
			pcall(vim.api.nvim_win_close, entry.float_win, true)
			entry.float_win = nil
		end
		return nil
	end

	local win_w = vim.api.nvim_win_get_width(dash_win)
	local win_h = vim.api.nvim_win_get_height(dash_win)
	if win_w < 20 or win_h < STAGE_H + 8 then
		return nil
	end

	entry.world.width = win_w

	if not (entry.float_buf and vim.api.nvim_buf_is_valid(entry.float_buf)) then
		local fb = vim.api.nvim_create_buf(false, true)
		vim.bo[fb].bufhidden = "wipe"
		vim.bo[fb].buftype = "nofile"
		vim.bo[fb].swapfile = false
		vim.bo[fb].modifiable = true
		local blank = {}
		for i = 1, STAGE_H do
			blank[i] = ""
		end
		vim.api.nvim_buf_set_lines(fb, 0, -1, false, blank)
		vim.bo[fb].modifiable = false
		entry.float_buf = fb
	end

	local win_cfg = {
		relative = "win",
		win = dash_win,
		row = math.max(0, win_h - STAGE_H),
		col = 0,
		width = win_w,
		height = STAGE_H,
		style = "minimal",
		border = "none",
		focusable = true, -- 允许直接接收鼠标点击；WinEnter 会立刻把焦点弹回 dash_win，绝不抢键盘
		zindex = 20,
	}

	if entry.float_win and vim.api.nvim_win_is_valid(entry.float_win) then
		pcall(vim.api.nvim_win_set_config, entry.float_win, win_cfg)
	else
		local ok, fw = pcall(vim.api.nvim_open_win, entry.float_buf, false, win_cfg)
		if not ok then
			return nil
		end
		entry.float_win = fw
		vim.wo[fw].winblend = 0
		vim.wo[fw].wrap = false
		vim.wo[fw].cursorline = false
		vim.wo[fw].winhighlight = "Normal:Normal,NormalNC:Normal,NormalFloat:Normal"

		-- 绑定底部浮层本身的所有点击（单击/连击），点击后立刻保持焦点在 dash_win
		if not vim.b[entry.float_buf].dashboard_pet_float_bound then
			vim.b[entry.float_buf].dashboard_pet_float_bound = true
			for _, lhs in ipairs({ "<LeftMouse>", "<2-LeftMouse>", "<3-LeftMouse>", "<4-LeftMouse>" }) do
				vim.keymap.set("n", lhs, function()
					M._on_click(dash_buf, true)
				end, { buffer = entry.float_buf, silent = true, nowait = true })
			end
			vim.api.nvim_create_autocmd("WinEnter", {
				buffer = entry.float_buf,
				callback = function()
					if vim.api.nvim_win_is_valid(dash_win) then
						vim.schedule(function()
							if vim.api.nvim_win_is_valid(dash_win) and vim.api.nvim_get_current_win() == fw then
								vim.api.nvim_set_current_win(dash_win)
							end
						end)
					end
				end,
			})
		end
	end

	return entry.float_buf
end

local function render(dash_buf, entry)
	local fb = ensure_strip_window(dash_buf, entry)
	if not fb then
		return
	end

	local w = entry.world
	local sw = w.width
	local canvas = {}
	for r = 1, STAGE_H do
		canvas[r] = {}
	end

	-- 底部零星几颗飘动小萤火虫
	for i = 1, 3 do
		local phase = (w.tick + i * 7) % 24
		local base_x = math.floor(sw * (i * 0.25))
		local fx = base_x + math.floor(math.sin(phase / 3.5) * 4)
		local fy = (phase % 6 < 3) and 2 or 3
		if fx >= 2 and fx <= sw - 1 then
			canvas[fy][fx] = { (phase % 8 == 0) and "✦" or "·", "#7dcfff", nil }
		end
	end

	-- 点击光点
	if w.laser then
		local lx = math.max(2, math.min(sw - 1, w.laser.x))
		canvas[STAGE_H][lx] = { (w.tick % 2 == 0) and "●" or "✦", "#f7768e", nil, true }
	end

	-- 画小黑猫与小狐狸
	local cat, fox = w.pets.cat, w.pets.fox
	for _, pet in ipairs({ fox, cat }) do
		local sprite_set = SPRITES[pet.kind]
		local frame
		if pet.state == "sleep" then
			frame = sprite_set.sleep
		elseif pet.state == "sit" or pet.state == "play" then
			frame = sprite_set.sit
		else
			frame = (w.tick % 2 == 0) and sprite_set.walk1 or sprite_set.walk2
		end
		local base_row = (pet.hop > 0) and 2 or 3
		blit_sprite(canvas, sw, frame, pet.x, base_row, pet.dir < 0)

		if pet.bubble then
			local b_row = (pet.state == "sleep") and 3 or ((pet.hop > 0) and 1 or 2)
			local b_col = pet.x + math.floor((SPRITE_W - vim.fn.strdisplaywidth(pet.bubble)) / 2)
			put_text(canvas, sw, b_row, b_col, pet.bubble, pet.bubble_fg, true)
		end
	end

	if cat.state == "play" and fox.state == "play" and math.abs(cat.x - fox.x) <= 9 then
		local mid = math.floor((cat.x + fox.x + SPRITE_W) / 2)
		put_text(canvas, sw, 1, mid, (w.tick % 2 == 0) and "♥" or "✦", "#f7768e", true)
	end

	vim.api.nvim_buf_clear_namespace(fb, NS, 0, -1)
	for r = 1, STAGE_H do
		local row_cells = canvas[r]
		local chunks = {}
		local cur_txt, cur_hl = "", nil
		for c = 1, sw do
			local cell = row_cells[c]
			local ch = cell and cell[1] or " "
			local hl = cell and get_hl(cell[2], cell[3], cell[4]) or nil
			if hl == cur_hl then
				cur_txt = cur_txt .. ch
			else
				if cur_txt ~= "" then
					chunks[#chunks + 1] = cur_hl and { cur_txt, cur_hl } or { cur_txt }
				end
				cur_txt, cur_hl = ch, hl
			end
		end
		if cur_txt ~= "" then
			chunks[#chunks + 1] = cur_hl and { cur_txt, cur_hl } or { cur_txt }
		end

		vim.api.nvim_buf_set_extmark(fb, NS, r - 1, 0, {
			virt_text = chunks,
			virt_text_pos = "overlay",
			virt_text_win_col = 0,
			priority = 50,
		})
	end
end

local function start_loop(dash_buf)
	local entry = entries[dash_buf]
	if not entry or not vim.api.nvim_buf_is_valid(dash_buf) then
		return
	end
	if entry.timer then
		if not entry.timer:is_closing() then
			entry.timer:stop()
			entry.timer:close()
		end
		entry.timer = nil
	end
	local timer = (vim.uv or vim.loop).new_timer()
	if not timer then
		return
	end
	entry.timer = timer
	timer:start(
		60,
		TICK_MS,
		vim.schedule_wrap(function()
			if not vim.api.nvim_buf_is_valid(dash_buf) then
				close_strip(entry)
				entries[dash_buf] = nil
				return
			end
			if vim.fn.bufwinid(dash_buf) == -1 then
				close_strip(entry)
				return
			end
			step_world(entry.world)
			render(dash_buf, entry)
		end)
	)
end

local function handle_click(dash_buf, from_strip)
	local entry = entries[dash_buf]
	if not entry then
		return
	end
	local dash_win = vim.fn.bufwinid(dash_buf)
	if dash_win == -1 or not vim.api.nvim_win_is_valid(dash_win) then
		return
	end

	local mp = vim.fn.getmousepos()
	local wpos = vim.api.nvim_win_get_position(dash_win)
	local rel_col = (mp.screencol or 1) - wpos[2]
	local sx = math.max(2, math.min(entry.world.width - 2, rel_col))

	local w = entry.world
	local petted = false
	-- 只有在底部舞台区域（或直接点到宠物所在横向范围）才判为摸摸，点上面空白处始终丢光点
	local win_h = vim.api.nvim_win_get_height(dash_win)
	local on_bottom = from_strip or mp.winid == entry.float_win or ((mp.screenrow or 0) >= wpos[1] + win_h - STAGE_H + 1)
	if on_bottom then
		for _, pet in ipairs({ w.pets.cat, w.pets.fox }) do
			if sx >= pet.x - 2 and sx <= pet.x + SPRITE_W + 1 then
				pet.state = "play"
				pet.timer = 10
				pet.hop = 3
				set_bubble(pet, "♥ ♥", "#f7768e", 10)
				petted = true
			end
		end
	end
	if not petted then
		w.laser = { x = sx, ttl = 55 }
		for _, pet in ipairs({ w.pets.cat, w.pets.fox }) do
			set_bubble(pet, "!", "#f7768e", 5)
		end
	end
	render(dash_buf, entry)

	-- 确保焦点始终留在 dash_win，键盘快捷键不受影响
	if vim.api.nvim_get_current_win() ~= dash_win then
		pcall(vim.api.nvim_set_current_win, dash_win)
	end
end

M._on_click = handle_click

local function clicked_menu_text(dash_buf, mp)
	local dash_win = vim.fn.bufwinid(dash_buf)
	if mp.winid ~= dash_win or not mp.line or mp.line < 1 then
		return false
	end
	local l = vim.api.nvim_buf_get_lines(dash_buf, mp.line - 1, mp.line, false)[1] or ""
	if l == "" or not l:match("[A-Za-z]") then
		return false
	end
	-- 只在点击位置确实落在文字非空白字符上（而非同行左右大片空白处）时，才交给菜单处理
	local col = mp.column or 0
	local s = math.max(1, col - 1)
	local e = math.min(#l, col + 1)
	return l:sub(s, e):find("%S") ~= nil
end

function M.attach(dash_buf)
	if not (dash_buf and vim.api.nvim_buf_is_valid(dash_buf)) then
		return
	end
	local dash_win = vim.fn.bufwinid(dash_buf)
	local win_w = (dash_win ~= -1 and vim.api.nvim_win_is_valid(dash_win)) and vim.api.nvim_win_get_width(dash_win)
		or vim.o.columns

	if not entries[dash_buf] then
		entries[dash_buf] = {
			world = create_world(win_w),
			timer = nil,
			float_buf = nil,
			float_win = nil,
		}
	end

	if not vim.b[dash_buf].dashboard_pets_bound then
		vim.b[dash_buf].dashboard_pets_bound = true

		-- 绑定单击与连续快速点击（<LeftMouse> ~ <4-LeftMouse>），确保每次点击即时响应
		for _, lhs in ipairs({ "<LeftMouse>", "<2-LeftMouse>", "<3-LeftMouse>", "<4-LeftMouse>" }) do
			vim.keymap.set("n", lhs, function()
				local mp = vim.fn.getmousepos()
				if clicked_menu_text(dash_buf, mp) then
					vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(lhs, true, false, true), "n", false)
				else
					handle_click(dash_buf, false)
				end
			end, { buffer = dash_buf, silent = true, nowait = true })
		end

		local group = vim.api.nvim_create_augroup("DashboardPets_" .. dash_buf, { clear = true })
		vim.api.nvim_create_autocmd({ "WinResized", "VimResized", "BufWinEnter" }, {
			group = group,
			callback = function()
				local e = entries[dash_buf]
				if not e or not vim.api.nvim_buf_is_valid(dash_buf) then
					return
				end
				if vim.fn.bufwinid(dash_buf) ~= -1 then
					render(dash_buf, e)
					if not e.timer then
						start_loop(dash_buf)
					end
				end
			end,
		})
		vim.api.nvim_create_autocmd("BufWinLeave", {
			group = group,
			buffer = dash_buf,
			callback = function()
				close_strip(entries[dash_buf])
			end,
		})
		vim.api.nvim_create_autocmd("BufWipeout", {
			group = group,
			buffer = dash_buf,
			once = true,
			callback = function()
				pcall(vim.api.nvim_del_augroup_by_id, group)
				close_strip(entries[dash_buf])
				entries[dash_buf] = nil
			end,
		})
	end

	render(dash_buf, entries[dash_buf])
	start_loop(dash_buf)
end

return M
