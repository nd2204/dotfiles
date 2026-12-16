-- Sketchy: spotify item (plugins-laptop/spotify.sh), split out of sb-right into its own bracket
-- click: play/pause · right-click: next track

local sb = require("../lib/sb")
local c = sb.c

local MAX_LENGTH = 20
local HALF_LENGTH = (MAX_LENGTH + 1) // 2

local function cut(s: string, n: number): string
    if n <= 0 then
        return "…"
    end
    local ok, offset = pcall(utf8.offset, s, n + 1)
    if ok and offset then
        return string.sub(s, 1, offset - 1) .. "…"
    end
    return s
end

local function len(s: string): number
    return utf8.len(s) or #s
end

-- port of set_label() in spotify.sh
local function trackLabel(track: string, artist: string): string
    local tl, al = len(track), len(artist)
    if tl + al > MAX_LENGTH then
        if tl > HALF_LENGTH and al > HALF_LENGTH then
            track = cut(track, if MAX_LENGTH % 2 == 0 then HALF_LENGTH - 2 else HALF_LENGTH - 1)
            artist = cut(artist, HALF_LENGTH - 2)
        elseif tl > HALF_LENGTH then
            track = cut(track, MAX_LENGTH - al - 1)
        elseif al > HALF_LENGTH then
            artist = cut(artist, MAX_LENGTH - tl - 1)
        end
    end
    if tl == 0 or al == 0 then
        return track .. artist
    end
    return track .. " < " .. artist
end

local function media(ctx)
    local m = ctx.data.media
    local playing = m ~= nil and m.playing
    local row = sb.hoverable({ gap = 0, h = sb.HIT, radius = sb.HIT / 2,
        onClick = "media toggle",
        onRightClick = "media next",
        help = if m then (m.title .. " — " .. m.artist) else "No Track",
        sb.space(6),
        -- playing:  (spotify)  paused:  (play-circle)
        sb.icon(if playing then 0xF1BC else 0xF144, { size = 20, weight = "bold", color = c.aqua, dy = 1,
            animate = 0.2 }),
    }, c.aqua)
    if playing and m then
        row[#row + 1] = sb.space(8)
        row[#row + 1] = sb.text{ text = trackLabel(m.title or "", m.artist or ""), dy = 1,
            appear = { opacity = 0, dx = -6, animate = 0.25 } }
    end
    row[#row + 1] = sb.space(sb.PAD)
    return ui.row(row)
end

function render(ctx: Context)
    if ctx.data.media == nil then
        return ui.box{ w = 0, h = 0 } -- nothing playing: hide the bracket
    end
    if sb.setup(ctx) then
        -- vertical bar: play/pause icon only (track in the tooltip)
        local m = ctx.data.media
        return sb.bracket{ w = sb.BG_HEIGHT, h = sb.BG_HEIGHT,
            ui.stack(sb.hoverable({ w = sb.HIT, h = sb.HIT, radius = sb.HIT / 2, align = "center",
                onClick = "media toggle", onRightClick = "media next",
                help = if m then (m.title .. " — " .. m.artist) else "No Track",
                sb.icon(if m and m.playing then 0xF1BC else 0xF144, { size = 18, weight = "bold", color = c.aqua,
                    animate = 0.2 }) }, c.aqua)) }
    end
    return sb.bracket{ sb.space(4), media(ctx), sb.space(4) }
end
