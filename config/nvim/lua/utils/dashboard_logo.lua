local M = {}

-- Elite Connected (7x42)：保留原版连笔咬合与细尖刺的紧凑艺术字，Y 具备清晰竖干
local ART = {
	[[  ▐    ▪    ▐        · ▐ ▪  .   ·     • ▐ ]],
	[[▄▄█   ▄▄▄  ▐█▄▗▄  ▄· ▄██▄▄▄ ▗████▄ ▄▖ ▄██ ]],
	[[███•  ███ •███▐██▐██ ██▌███ ███ ▀█.██▪███ ]],
	[[███▪  ▐██·▐██▙▐██ ▀███▀ ▐██·▀████▄ ▐█▌███ ]],
	[[███▗▖ ▐██ ▐██▀███  ▐██· ▐██  ▀▀▀██▌▐█▌███ ]],
	[[▐██▌▐▌▐██▌███ ███  ▐██▪ ▐██▌███▄██▌▐██▄███]],
	[[.▀▀▀▀ ▀▀▀▀▀▀▀ ▐█▪  ▀▀▀ •▀▀▀▀ ▀▀▀▀▀  ▀▀▀▀▀ ]],
}

-- 12 套二维真彩色渐变色盘（仅在打开新 Dashboard 时随机切换；同一窗口缩放/开关侧边栏保持不变）
local PALETTES = {
	-- 1. 彩虹棱镜（暖橙粉 + 青绿蓝）
	{
		name = "prism",
		tl = { 0xa3, 0xd9, 0x77 },
		tr = { 0xfb, 0x71, 0x85 },
		bl = { 0x67, 0xe8, 0xf9 },
		br = { 0x60, 0xa5, 0xfa },
		top_mid = { 0xfb, 0x92, 0x3c },
	},
	-- 2. 极光绿青紫
	{
		name = "aurora",
		tl = { 0x4a, 0xde, 0x80 },
		tr = { 0x38, 0xbd, 0xf8 },
		bl = { 0x2d, 0xd4, 0xbf },
		br = { 0xa7, 0x8b, 0xfa },
	},
	-- 3. 落日琥珀珊瑚紫
	{
		name = "sunset",
		tl = { 0xfb, 0xbf, 0x24 },
		tr = { 0xf4, 0x72, 0xb6 },
		bl = { 0xf9, 0x73, 0x16 },
		br = { 0x81, 0x8c, 0xf8 },
	},
	-- 4. Tokyo Night 霓虹
	{
		name = "tokyo",
		tl = { 0x7d, 0xcf, 0xff },
		tr = { 0xbb, 0x9a, 0xf7 },
		bl = { 0x7a, 0xa2, 0xf7 },
		br = { 0xf7, 0x76, 0x8e },
	},
	-- 5. 清新马卡龙
	{
		name = "candy",
		tl = { 0xa3, 0xe6, 0x35 },
		tr = { 0xfd, 0xe0, 0x47 },
		bl = { 0x38, 0xbd, 0xf8 },
		br = { 0xc0, 0x84, 0xfc },
	},
	-- 6. 樱花晚霞
	{
		name = "sakura",
		tl = { 0xff, 0xb7, 0xc5 },
		tr = { 0xfb, 0x71, 0x85 },
		bl = { 0xfd, 0xba, 0x74 },
		br = { 0xd8, 0xb4, 0xfe },
	},
	-- 7. 赛博合成波（青蓝 + 品红）
	{
		name = "synthwave",
		tl = { 0x22, 0xd3, 0xee },
		tr = { 0xf4, 0x3f, 0x5e },
		bl = { 0x81, 0x8c, 0xf8 },
		br = { 0xe8, 0x79, 0xf9 },
		top_mid = { 0xa8, 0x55, 0xf7 },
	},
	-- 8. 深海荧光蓝绿
	{
		name = "ocean",
		tl = { 0x67, 0xe8, 0xf9 },
		tr = { 0x38, 0xbd, 0xf8 },
		bl = { 0x34, 0xd3, 0x99 },
		br = { 0x63, 0x66, 0xf1 },
	},
	-- 9. 翡翠森系薄荷
	{
		name = "emerald",
		tl = { 0xbe, 0xf2, 0x64 },
		tr = { 0x34, 0xd3, 0x99 },
		bl = { 0x2d, 0xd4, 0xbf },
		br = { 0x38, 0xbd, 0xf8 },
	},
	-- 10. 黄金蜜桃日出
	{
		name = "peach",
		tl = { 0xfe, 0xf0, 0x8a },
		tr = { 0xfb, 0x92, 0x3c },
		bl = { 0xfd, 0xa4, 0xaf },
		br = { 0xf4, 0x72, 0xb6 },
	},
	-- 11. 冰川星尘
	{
		name = "glacier",
		tl = { 0xe0, 0xf2, 0xfe },
		tr = { 0x93, 0xc5, 0xfd },
		bl = { 0x7d, 0xd3, 0xfc },
		br = { 0xc4, 0xb5, 0xfd },
	},
	-- 12. 浆果霓虹
	{
		name = "berry",
		tl = { 0xf9, 0xa8, 0xd4 },
		tr = { 0xc0, 0x84, 0xfc },
		bl = { 0xfb, 0x71, 0x85 },
		br = { 0x60, 0xa5, 0xfa },
	},
}

local seeded = false
local last_palette_idx = nil

---@param buf? number
local function pick_palette(buf)
	if buf and vim.api.nvim_buf_is_valid(buf) then
		local cached = vim.b[buf].dashboard_logo_palette_idx
		if cached and PALETTES[cached] then
			return PALETTES[cached]
		end
	end

	if not seeded then
		math.randomseed(os.time() + vim.fn.getpid() + math.floor((vim.uv or vim.loop).hrtime() % 100000))
		seeded = true
	end
	local idx = math.random(1, #PALETTES)
	if #PALETTES > 1 and idx == last_palette_idx then
		idx = (idx % #PALETTES) + 1
	end
	last_palette_idx = idx

	if buf and vim.api.nvim_buf_is_valid(buf) then
		vim.b[buf].dashboard_logo_palette_idx = idx
	end
	return PALETTES[idx]
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function lerp_rgb(c1, c2, t)
	return {
		lerp(c1[1], c2[1], t),
		lerp(c1[2], c2[2], t),
		lerp(c1[3], c2[3], t),
	}
end

local function sample_color(palette, u, v)
	local top
	if palette.top_mid then
		if u < 0.5 then
			top = lerp_rgb(palette.tl, palette.top_mid, u * 2)
		else
			top = lerp_rgb(palette.top_mid, palette.tr, (u - 0.5) * 2)
		end
	else
		top = lerp_rgb(palette.tl, palette.tr, u)
	end
	local bottom = lerp_rgb(palette.bl, palette.br, u)
	local rgb = lerp_rgb(top, bottom, v)
	return string.format(
		"#%02x%02x%02x",
		math.floor(rgb[1] + 0.5),
		math.floor(rgb[2] + 0.5),
		math.floor(rgb[3] + 0.5)
	)
end

local function split_chars(str)
	local chars = {}
	local count = vim.fn.strchars(str)
	for i = 0, count - 1 do
		chars[#chars + 1] = vim.fn.strcharpart(str, i, 1)
	end
	return chars
end

local ROWS = {}
local WIDTH = 0
for i, line in ipairs(ART) do
	ROWS[i] = split_chars(line)
	WIDTH = math.max(WIDTH, #ROWS[i])
end

--- 生成带二维真彩色渐变的 Dashboard 标题区块（同一 Dashboard buffer 缩放/开关侧栏时配色锁定）
---@param dashboard? table
function M.section(dashboard)
	local buf = dashboard and dashboard.buf or nil
	local palette = pick_palette(buf)
	local height = #ROWS
	local items = {}

	for r = 1, height do
		local v = height > 1 and (r - 1) / (height - 1) or 0
		local chunks = {}
		for c, ch in ipairs(ROWS[r]) do
			if ch ~= " " then
				local u = WIDTH > 1 and (c - 1) / (WIDTH - 1) or 0
				local hl_name = string.format("DashLogo_%s_%d_%d", palette.name, r, c)
				vim.api.nvim_set_hl(0, hl_name, { fg = sample_color(palette, u, v) })
				chunks[#chunks + 1] = { ch, hl = hl_name }
			else
				chunks[#chunks + 1] = { " " }
			end
		end
		items[#items + 1] = {
			align = "center",
			text = chunks,
			padding = r == height and 3 or 0,
		}
	end

	return items
end

return M
