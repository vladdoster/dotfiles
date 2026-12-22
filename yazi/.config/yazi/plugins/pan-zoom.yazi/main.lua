--- @since 26.1.22

local MAX_LEVEL = 8 -- 16x
local PAN_STEP = 0.25 -- fraction of visible area

local FALLBACK = {
	up = { "arrow", { "prev" } },
	down = { "arrow", { "next" } },
	left = { "leave", {} },
	right = { "enter", {} },
}

local function scale(level) return 2 ^ (level / 2) end

-- one sync step so rapid key presses never read stale state
local step = ya.sync(function(st, action)
	local h = cx.active.current.hovered
	if not h then
		return
	end
	if st.url ~= h.url then
		st.url, st.view = Url(h.url), { level = 0, x = 0.5, y = 0.5 }
	end

	local v = st.view
	local level = v.level
	if action == "in" or action == "out" then
		level = ya.clamp(0, level + (action == "in" and 1 or -1), MAX_LEVEL)
		if level == v.level then
			return
		end
	elseif level == 0 then
		return ya.emit(table.unpack(FALLBACK[action]))
	end

	local d, half = PAN_STEP / scale(level), 0.5 / scale(level)
	local x = v.x + (action == "left" and -d or action == "right" and d or 0)
	local y = v.y + (action == "up" and -d or action == "down" and d or 0)
	st.view = { level = level, x = ya.clamp(half, x, 1 - half), y = ya.clamp(half, y, 1 - half) }
	return { url = Url(h.url), view = st.view }
end)

local get = ya.sync(function(st, url) return st.url == url and st.view or nil end)

local reset = ya.sync(function(st, url)
	if st.url == url then
		st.view = { level = 0, x = 0.5, y = 0.5 }
	end
end)

local function canvas(area)
	local cw, ch = rt.term.cell_size()
	if not cw then
		return rt.preview.max_width, rt.preview.max_height
	end
	return math.min(rt.preview.max_width, math.floor(area.w * cw)),
		math.min(rt.preview.max_height, math.floor(area.h * ch))
end

local function render(file, area, view)
	local info = ya.image_info(file.url)
	if not info then
		return false
	end

	local z = scale(view.level)
	local w, h = math.max(1, math.ceil(info.w / z)), math.max(1, math.ceil(info.h / z))
	local x = ya.clamp(0, math.floor(view.x * info.w - w / 2), info.w - w)
	local y = ya.clamp(0, math.floor(view.y * info.h - h / 2), info.h - h)
	local cw, ch = canvas(area)

	-- shortcut: crop runs before -auto-orient, so pan axes follow raw pixels on EXIF-rotated photos
	local tmp = os.tmpname()
	-- stylua: ignore
	local output, err = Command("magick"):arg {
		tostring(file.path) .. "[0]",
		"-crop", string.format("%dx%d+%d+%d", w, h, x, y), "+repage",
		"-auto-orient", "-strip",
		"-resize", string.format("%dx%d", cw, ch),
		"-quality", rt.preview.image_quality,
		"WEBP:" .. tmp,
	}:output()

	if not output or not output.status.success then
		ya.notify {
			title = "pan-zoom",
			content = err and tostring(err) or output.stderr,
			timeout = 5,
			level = "error",
		}
		return false
	end
	ya.image_show(Url(tmp), area)
	os.remove(tmp)
	return true
end

local function peek(_, job)
	local view = get(Url(job.file.url)) or { level = 0, x = 0.5, y = 0.5 }
	if view.level == 0 then
		local info = ya.image_info(job.file.url)
		local cw, ch = canvas(job.area)
		-- builtin previewer only downscales, so upscale small images here
		if not info or info.w >= cw or info.h >= ch then
			return require("image"):peek(job)
		end
	end
	render(job.file, job.area, view)
end

local function seek() end

local function entry(_, job)
	local cur = step(job.args[1])
	if not cur then
		return
	end

	Stat = Stat or Cha -- TODO: remove
	local stat = Stat { mode = tonumber("100644", 8) }
	-- File takes ownership of the url, so pass a copy
	local file = File { url = Url(cur.url), cha = stat, stat = stat, lstat = stat }
	if not render(file, ui.area("preview"), cur.view) then
		reset(cur.url)
	end
end

return { peek = peek, seek = seek, entry = entry }
