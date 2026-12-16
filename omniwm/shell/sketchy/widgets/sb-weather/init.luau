-- Sketchy: weather_bracket = weather + weather.moon (plugins/weather.sh)

interval = 3600 -- update_freq=3600

local sb = require("../lib/sb")
local c = sb.c

-- moon phase glyphs from plugins/weather.sh
local MOON = {
    0xE38D, -- New Moon
    0xE3D8, -- Waxing Crescent
    0xE3DC, -- First Quarter
    0xE3DF, -- Waxing Gibbous
    0xE39B, -- Full Moon
    0xE3D1, -- Waning Gibbous
    0xE3CE, -- Last Quarter
    0xE3D1, -- Waning Crescent
}
local SYNODIC = 29.530588853
local KNOWN_NEW_MOON = 947182440 -- 2000-01-06 18:14 UTC

local function moonIndex(seconds: number): number
    local age = ((seconds - KNOWN_NEW_MOON) / 86400) % SYNODIC
    return (math.floor(age / SYNODIC * 8 + 0.5) % 8) + 1
end

local function label(w): string
    if not w or w.access ~= "ok" then
        return "N/a"
    end
    local unit = if string.find(w.unit or "C", "F") then "℉" else "℃"
    local temp = tostring(math.floor(w.temp + 0.5)) .. unit
    if w.place and w.place ~= "" then
        return w.place .. " · " .. temp
    end
    return temp
end

function render(ctx: Context)
    local w = ctx.data.weather
    local day = ctx.data.seconds or 0
    return sb.bracket(sb.hoverable({ popout = true,
        sb.space(6),
        sb.icon(0xF2C7, { size = 15, weight = "bold", color = c.purple, dy = 1 }),
        sb.space(4),
        sb.text{ text = label(w), dy = 1 },
        sb.space(4),
        sb.icon(MOON[moonIndex(day)], { size = 22, weight = "bold", color = c.fg, frame = 32 }),
        sb.space(6),
    }))
end

function popout(ctx: Context)
    local w = ctx.data.weather
    if not w or w.access ~= "ok" then
        return ui.column{ pad = 14, gap = 6, fill = c.black1, radius = 14,
            sb.text{ text = "Weather unavailable", size = 13 },
            sb.text{ text = "Settings › Network & Permissions", size = 11, weight = "bold", color = c.grey1 } }
    end
    local function line(icon: string, text: string, color: string)
        return ui.row{ gap = 8, sb.symbol(icon, { size = 13, color = color, w = 18 }),
            sb.text{ text = text, size = 13, weight = "bold" } }
    end
    local unit = if string.find(w.unit or "C", "F") then "℉" else "℃"
    local rows = { pad = 14, gap = 8, fill = c.black1, radius = 14, border = c.grey, borderWidth = 1,
        ui.row{ gap = 8, sb.symbol(w.symbol, { size = 18, color = c.yellow }),
            sb.text{ text = (w.place or "") .. "  " .. math.floor(w.temp + 0.5) .. unit, size = 15 } },
        sb.text{ text = w.condition, size = 12, weight = "bold", color = c.aqua },
    }
    if w.high and w.low then
        rows[#rows + 1] = line("thermometer.medium", string.format("H %d%s  L %d%s", math.floor(w.high + 0.5), unit,
            math.floor(w.low + 0.5), unit), c.orange)
    end
    if w.feels then
        rows[#rows + 1] = line("figure.walk", string.format("Feels %d%s", math.floor(w.feels + 0.5), unit), c.purple)
    end
    if w.humidity then
        rows[#rows + 1] = line("humidity.fill", ctx.format.percent(w.humidity > 1 and w.humidity / 100 or w.humidity), c.blue)
    end
    if w.rain then
        rows[#rows + 1] = line("cloud.rain.fill", ctx.format.percent(w.rain > 1 and w.rain / 100 or w.rain), c.aqua)
    end
    return ui.column(rows)
end
