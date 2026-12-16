-- Sketchy: cpu_usage + mem_usage (items/cpu_usage.sh, items/mem_usage.sh)
-- icon · 30-sample graph · percentage; click opens the system details panel (lib/panels.luau)

interval = 10 -- update_freq=10

local sb = require("../lib/sb")
local panels = require("../lib/panels")
local c = sb.c

local function meter(ctx, key: string, symbol: string, value: number?, color: string, tick, lead: number)
    local hist = sb.history(ctx, key, value, tick) -- keep sampling: the system panel graphs it
    if sb.V then
        -- vertical bar: icon over the percentage, no graph
        return ui.column{ gap = 0, w = sb.HIT,
            sb.space(lead),
            sb.symbol(symbol, { size = 14, color = color }),
            sb.space(2),
            sb.text{ text = if value then string.format("%d%%", math.floor(value + 0.5)) else "0%", size = 10 },
        }
    end
    return ui.row{ gap = 0, h = sb.INNER_HEIGHT,
        sb.space(lead),
        sb.symbol(symbol, { size = 16, color = color, dy = 1 }),
        sb.space(6),
        sb.graph(hist, 30, 15, color, "44"),
        sb.space(6),
        sb.text{ text = if value then string.format("%d%%", math.floor(value + 0.5)) else "0%",
            reserve = "100%", dy = 1 },
    }
end

function render(ctx: Context)
    local cpu = ctx.data.cpu
    local mem = ctx.data.memory
    local tick = tostring(cpu) .. ":" .. tostring(mem)
    local vertical = sb.setup(ctx)
    return sb.bracket{
        sb.space(4),
        -- click: system details panel; hover area is inset (sb.HIT) inside the pill
        sb.hit({ popout = true,
            help = "System details",
            meter(ctx, "cpu", "cpu", cpu, c.green, tick, if vertical then 6 else 8),
            meter(ctx, "mem", "memorychip", mem, c.aqua, tick, 6), -- cpu ↔ ram gap
            sb.space(if vertical then 6 else 10),
        }),
        sb.space(4),
    }
end

function popout(ctx: Context)
    return panels.system(ctx)
end
