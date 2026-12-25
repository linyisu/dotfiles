local M = {}

local uv = vim.uv or vim.loop
local installed = false

---@type table<string, boolean>
local exec_cache = {}
---@type table<number, snacks.image.inline>
local inline_instances = {}
---@type table<string, boolean>
local in_flight = {}
---@type table<string, boolean>
local failed_hashes = {}

local FFMPEG_EXTS = {
	jpg = true,
	jpeg = true,
	webp = true,
	bmp = true,
	gif = true,
	tiff = true,
	tif = true,
	avif = true,
	heic = true,
	ico = true,
	mp4 = true,
	mov = true,
	avi = true,
	mkv = true,
	webm = true,
}

---@param bin string
---@return boolean
local function has_bin(bin)
	if exec_cache[bin] == nil then
		exec_cache[bin] = vim.fn.executable(bin) == 1
	end
	return exec_cache[bin]
end

local function has_magick()
	return has_bin("magick") or has_bin("convert")
end

local function has_identify()
	return has_bin("magick") or has_bin("identify")
end

local function cache_dir()
	local dir = (Snacks.image.config.cache or (vim.fn.stdpath("cache") .. "/snacks/image")) .. "/diagrams"
	vim.fn.mkdir(dir, "p")
	return dir
end

---@param buf number
local function refresh_buf(buf)
	if not vim.api.nvim_buf_is_valid(buf) then
		inline_instances[buf] = nil
		return
	end
	local inst = inline_instances[buf]
	if inst then
		inst:update()
	end
end

--- 异步执行外部命令生成图片缓存；失败静默忽略，不弹任何报错
---@param key string
---@param cmd string[]
---@param out_file string
---@param buf number
local function compile_async(key, cmd, out_file, buf)
	if in_flight[key] or failed_hashes[key] then
		return
	end
	in_flight[key] = true
	vim.system(cmd, { text = true }, function(res)
		in_flight[key] = nil
		local st = uv.fs_stat(out_file)
		local ok = res.code == 0 and st ~= nil and (st.size or 0) > 0
		if not ok then
			failed_hashes[key] = true
			pcall(vim.fs.rm, out_file)
			return
		end
		vim.schedule(function()
			refresh_buf(buf)
		end)
	end)
end

---@param content string
---@param buf number
---@return string|nil
local function render_d2(content, buf)
	if not has_bin("d2") then
		return nil
	end
	local bg = vim.o.background == "light" and "light" or "dark"
	local theme = bg == "dark" and "200" or "0"
	-- 有 magick 时优先生成 SVG（无需无头浏览器、速度极快）；否则直接尝试 PNG
	local out_ext = has_magick() and "svg" or "png"
	local hash = vim.fn.sha256("d2:" .. theme .. ":" .. out_ext .. ":" .. content):sub(1, 16)
	local dir = cache_dir()
	local src_file = dir .. "/" .. hash .. ".d2"
	local out_file = dir .. "/" .. hash .. "." .. out_ext

	if uv.fs_stat(out_file) then
		return out_file
	end
	if failed_hashes[hash] then
		return nil
	end
	if not uv.fs_stat(src_file) then
		local fd = io.open(src_file, "w")
		if not fd then
			return nil
		end
		fd:write(content)
		fd:close()
	end

	compile_async(hash, { "d2", "--theme", theme, "--pad", "24", src_file, out_file }, out_file, buf)
	return nil
end

---@param content string
---@param buf number
---@return string|nil
local function render_dot(content, buf)
	if not has_bin("dot") then
		return nil
	end
	local bg = vim.o.background == "light" and "light" or "dark"
	local fg = bg == "dark" and "#c0caf5" or "#1f2335"
	local edge = bg == "dark" and "#7aa2f7" or "#3d59a1"
	local hash = vim.fn.sha256("dot:" .. bg .. ":" .. content):sub(1, 16)
	local dir = cache_dir()
	local src_file = dir .. "/" .. hash .. ".dot"
	local out_file = dir .. "/" .. hash .. ".png"

	if uv.fs_stat(out_file) then
		return out_file
	end
	if failed_hashes[hash] then
		return nil
	end
	if not uv.fs_stat(src_file) then
		local fd = io.open(src_file, "w")
		if not fd then
			return nil
		end
		fd:write(content)
		fd:close()
	end

	compile_async(hash, {
		"dot",
		"-Tpng",
		"-Gdpi=144",
		"-Gbgcolor=transparent",
		"-Gfontcolor=" .. fg,
		"-Ncolor=" .. edge,
		"-Nfontcolor=" .. fg,
		"-Ecolor=" .. edge,
		"-Efontcolor=" .. fg,
		src_file,
		"-o",
		out_file,
	}, out_file, buf)
	return nil
end

function M.setup()
	if installed then
		return
	end
	installed = true

	local doc = require("snacks.image.doc")
	local inline = require("snacks.image.inline")
	local convert = require("snacks.image.convert")

	-- 1. 仅在终端支持 Kitty 图形协议时挂载文档渲染，避免在不支持的终端弹出浮窗或异常
	local orig_attach = doc._attach
	doc._attach = function(buf)
		if not Snacks.image.supports_terminal() then
			return
		end
		return orig_attach(buf)
	end

	-- 2. 记录每个 buffer 的 inline 渲染实例，便于异步图表编译完成后自动刷新
	local orig_inline_new = inline.new
	inline.new = function(buf)
		local inst = orig_inline_new(buf)
		inline_instances[buf] = inst
		vim.api.nvim_create_autocmd({ "BufWipeout", "BufDelete" }, {
			buffer = buf,
			once = true,
			callback = function()
				inline_instances[buf] = nil
			end,
		})
		return inst
	end

	-- 3. 按环境能力静默过滤/转换：缺少对应 CLI 时直接返回 nil，保持普通代码块展示、零报错
	local orig_img = doc._img
	doc._img = function(ctx)
		if ctx.lang == "mermaid" and not has_bin("mmdc") then
			return nil
		end

		if ctx.lang == "d2" or ctx.lang == "dot" or ctx.lang == "graphviz" then
			if not ctx.content then
				return nil
			end
			local content = vim.treesitter.get_node_text(ctx.content.node, ctx.buf, { metadata = ctx.content.meta })
			local out = ctx.lang == "d2" and render_d2(content, ctx.buf) or render_dot(content, ctx.buf)
			if not out then
				return nil
			end
			local patched = vim.tbl_extend("force", ctx, {
				content = vim.NIL,
				meta = vim.tbl_extend("force", ctx.meta or {}, { ["image.src"] = out }),
			})
			patched.content = nil
			return orig_img(patched)
		end

		local img = orig_img(ctx)
		if not img then
			return nil
		end

		if img.type == "math" then
			if img.ext == "math.tex" and not (has_bin("tectonic") or has_bin("pdflatex")) then
				return nil
			end
			if img.ext == "math.typ" and not has_bin("typst") then
				return nil
			end
		end

		-- 无 magick 时，文档内仅对 PNG 或 ffmpeg 支持的位图/视频启用渲染，其余格式（如 SVG/PDF）静默跳过
		if img.type == "image" and img.src and not has_magick() then
			local ext = vim.fn.fnamemodify(img.src:gsub("#page=%d+$", ""), ":e"):lower()
			if ext ~= "png" and not (has_bin("ffmpeg") and FFMPEG_EXTS[ext]) then
				return nil
			end
		end

		return img
	end

	-- 4. 统一增强 snacks.image.convert（直接打开图片文件、Picker 预览、Markdown 图片全部受益）：
	--    - 无 magick 时用 ffmpeg 接管 jpg/webp/gif/bmp/mp4 等转 PNG（自动限宽 1920x1080）
	--    - 无 identify 时跳过 identify 步骤（snacks.image.util.dim 已支持纯 Lua 读取 PNG 尺寸）
	local orig_convert = convert.convert
	convert.convert = function(opts)
		local conv = orig_convert(opts)
		if not conv or not conv.steps then
			return conv
		end

		if not has_magick() and has_bin("ffmpeg") then
			for _, step in ipairs(conv.steps) do
				if step.name == "convert" then
					local src_ext = vim.fn.fnamemodify((step.meta and step.meta.src) or "", ":e"):lower()
					if FFMPEG_EXTS[src_ext] or src_ext == "data" then
						step.cmd = {
							ft = "png",
							cmd = {
								cmd = "ffmpeg",
								args = {
									"-y",
									"-loglevel",
									"error",
									"-i",
									"{src}",
									"-frames:v",
									"1",
									"-vf",
									"scale='min(1920,iw)':'min(1080,ih)':force_original_aspect_ratio=decrease",
									"{file}",
								},
							},
						}
					end
				end
			end
		end

		if not has_identify() then
			conv.steps = vim.tbl_filter(function(step)
				return step.name ~= "identify"
			end, conv.steps)
		end

		return conv
	end
end

return M
