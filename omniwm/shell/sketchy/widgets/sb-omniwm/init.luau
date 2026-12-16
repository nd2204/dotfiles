-- Sketchy: OmniWM logo pill (port of the default `omniwm` widget)
--   click / right-click : shell menu
--   Secure Input on     : omniwm.lock glyph
--   keyboard mode       : pill grows with a mode chip (Paused / Prefix / Window Mode)

local sb = require("../lib/sb")
local c = sb.c

local DEFAULT_COLOR = c.orange

local function iconColor(settings): string
    local color = settings.iconColor
    if type(color) == "string" and (#color == 7 or #color == 9) and string.match(color, "^#%x+$") then
        return color
    end
    return DEFAULT_COLOR
end

-- keyboard mode chip, sketchy-styled (keyboard-mode.luau equivalent)
local function modeChip(mode: string?)
    if mode == nil or mode == "normal" then
        return nil
    end
    local paused = mode == "paused"
    local tint = if paused then c.yellow else c.green
    local label = if paused then "Paused" elseif mode == "prefix" then "Prefix" else "Window Mode"
    local help = if paused then "OmniWM shortcuts are paused."
        elseif mode == "prefix" then "Prefix: the next key runs an OmniWM command. Escape cancels."
        else "Window mode: keys run OmniWM commands until you press Escape."
    return ui.row{ h = sb.INNER_HEIGHT - 4, gap = 0, radius = (sb.INNER_HEIGHT - 4) / 2, fill = tint .. "2E",
        help = help, appear = { opacity = 0, scale = 0.8, animate = 0.2 },
        sb.hspace(8),
        sb.symbol(if paused then "pause.fill" else "keyboard", { size = 11, color = tint }),
        sb.hspace(5),
        sb.text{ text = label, size = 12, color = tint },
        sb.hspace(9) }
end

function render(ctx: Context)
    local vertical = sb.setup(ctx)
    local style = ctx.data.bar.style
    local locked = style.secureInput == true
    local glyph = ui.symbol{ name = if locked then "omniwm.lock" else "omniwm", size = 17, w = 17, h = 17,
        color = iconColor(ctx.data.settings or {}) }
    local help = if locked then "Secure Input is on: Option shortcuts are paused" else "Window manager controls"

    local button = ui.stack(sb.hoverable({ w = sb.HIT, h = sb.HIT, radius = sb.HIT / 2, align = "center",
        onClick = "shell menu", onRightClick = "shell menu", help = help, popout = false,
        glyph }))

    local chip = modeChip(style.keyboardMode)
    if chip == nil then
        -- plain round pill: same 34pt circle as the other single-icon pills
        return sb.bracket{ w = sb.BG_HEIGHT, h = sb.BG_HEIGHT,
            ui.stack{ w = sb.BG_HEIGHT, h = sb.BG_HEIGHT, align = "center", button } }
    end
    if vertical then
        -- vertical bar: the label doesn't fit, show a coloured dot (mode name in the tooltip)
        local paused = style.keyboardMode == "paused"
        return sb.bracket{ sb.space(4), button, sb.space(2),
            ui.box{ w = 8, h = 8, radius = 4, fill = if paused then c.yellow else c.green,
                help = "Keyboard mode: " .. style.keyboardMode },
            sb.space(8) }
    end
    return sb.bracket{ sb.space(4), button, sb.space(2), chip, sb.space(4) }
end
