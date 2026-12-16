-- Sketchy: volume pill (items/volume.sh)
--   click: sound panel · scroll: ±5 · right-click: mute

local sb = require("../lib/sb")
local panels = require("../lib/panels")

function render(ctx: Context)
    local v = ctx.data.volume or 0
    local muted = ctx.data.muted == true
    return panels.circle(panels.volumeSymbol(v, muted), if muted then sb.c.grey1 else sb.c.blue, {
        help = string.format("Volume %d%%", math.floor(v + 0.5)),
        onScroll = function(_, event)
            omniwm.run("volume " .. (if (event.dy or 0) > 0 then "up 5" else "down 5"))
        end,
        onRightClick = "volume mute",
    })
end

function popout(ctx: Context)
    return panels.volume(ctx)
end
