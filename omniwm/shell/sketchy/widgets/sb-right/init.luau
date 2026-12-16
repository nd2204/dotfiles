-- Sketchy: right_bracket = control center + (battery) + clock_bracket
-- (plugins-laptop/battery.sh, items/clock.sh); media, wifi, volume live in their own pills
-- control center / battery open sketchy popout panels (lib/panels.luau)

interval = 10 -- clock/battery update_freq=10

local sb = require("../lib/sb")
local panels = require("../lib/panels")
local c = sb.c

-- a clickable part of the bracket that opens the popout panel
local function entry(part: string, help: string, props)
    props.key = "sb-" .. part
    props.popout = true
    props.help = help
    if sb.V then
        props.w = props.w or sb.INNER_HEIGHT
    else
        props.h = props.h or sb.INNER_HEIGHT
    end
    props.gap = props.gap or 0
    props.radius = sb.INNER_HEIGHT / 2
    props.hover = "#FFFFFF14"
    props.hoverAnimate = 0.15
    props.cursor = "pointer"
    props.onClick = function(ctx)
        ctx.state.part = part
    end
    return sb.line(props)
end

local function battery(ctx)
    local p = ctx.data.battery
    if p == nil then
        return nil -- desktop: no battery
    end
    local pct = math.floor(p + 0.5)
    local symbol, color = panels.batteryLook(pct, ctx.data.charging)
    if sb.V then
        -- vertical bar: icon over the number
        return entry("battery", "Battery " .. pct .. "%", {
            sb.space(6),
            sb.symbol(symbol, { size = 14, color = color }),
            sb.space(2),
            sb.text{ text = tostring(pct), size = 10 },
            sb.space(6),
        })
    end
    return entry("battery", "Battery", {
        sb.space(12),
        sb.symbol(symbol, { size = 18, color = color, dy = 1 }),
        sb.space(8),
        sb.text{ text = pct .. "%", reserve = "100%", dy = 1 },
        sb.space(12),
    })
end

local function clock(ctx)
    local now = ctx.data.seconds or 0
    local hour = tonumber(os.date("%H", now)) or 0
    local minute = os.date("%M", now)
    local label = os.date("%a %b %d ", now) .. tostring(hour) .. ":" .. minute
    local astronomy = if hour < 17 then "sun.max.fill" else "moon.stars.fill"
    local open = function(ctx)
        ctx.state.part = "calendar"
    end
    if sb.V then
        -- vertical bar: HH over MM, then the sun/moon; full date in the tooltip
        return sb.hit({ key = "sb-calendar", popout = true, help = label, onClick = open,
            sb.space(6),
            sb.text{ text = string.format("%02d", hour), size = 13 },
            sb.text{ text = minute, size = 13 },
            sb.space(4),
            sb.symbol(astronomy, { size = 12, color = c.fg }),
            sb.space(6),
        })
    end
    return ui.row(sb.hoverable({ gap = 0, h = sb.HIT, radius = sb.HIT / 2,
        -- in-bar calendar panel (like the default clock), not Calendar.app
        key = "sb-calendar",
        popout = true,
        help = "Calendar",
        onClick = function(ctx)
            ctx.state.part = "calendar"
        end,
        sb.space(10),
        sb.text{ text = label, dy = 1 },
        sb.space(8),
        sb.symbol(astronomy, { size = 16, color = c.fg, dy = 1 }),
        sb.space(10),
    }))
end

-- control center button: round cell at the left edge of the pill
local function control(ctx)
    return ui.stack{ key = "sb-control", popout = true, help = "Control Center",
        w = sb.HIT, h = sb.HIT, radius = sb.HIT / 2, align = "center",
        hover = "#FFFFFF14", hoverAnimate = 0.15, cursor = "pointer", pressScale = 0.94,
        onClick = function(ctx)
            ctx.state.part = "control" -- always open on the overview
        end,
        sb.symbol("switch.2", { size = 14, color = c.fg }) }
end

function render(ctx: Context)
    sb.setup(ctx)
    local items = { sb.space(6), control(ctx), sb.space(6) }
    local charge = battery(ctx)
    if charge then
        items[#items + 1] = sb.inner{ charge }
    end
    items[#items + 1] = sb.space(4)
    items[#items + 1] = clock(ctx)
    items[#items + 1] = sb.space(4)
    return sb.bracket(items)
end

-- tiles inside the control center switch it to a detail view via ctx.state.part
local VIEWS = {
    control = panels.control,
    calendar = panels.calendar,
    battery = panels.battery,
    wifi = panels.wifi,
    volume = panels.volume,
}

function popout(ctx: Context)
    return (VIEWS[ctx.state.part] or panels.control)(ctx)
end
