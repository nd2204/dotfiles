-- Sketchy: shared tokens & helpers, mirrors ~/.config/sketchybar/globals.sh

local sb = {}

sb.FONT = "JetBrainsMono Nerd Font"
-- icons: proportional Nerd Font variant, glyphs are not squeezed into one mono cell
sb.ICON_FONT = "JetBrainsMono Nerd Font Propo"

-- globals.sh palette (gruvbox-ish)
sb.c = {
    aqua = "#8EC07C",
    black = "#000000",
    black0 = "#191919",
    black1 = "#282828",
    fg = "#EBDBB2",
    blue = "#8AA98A",
    green = "#B8BB26",
    yellow = "#E5AF48",
    orange = "#E78A4E",
    purple = "#D3869B",
    red = "#E67E80",
    grey = "#3F3F3F",
    grey1 = "#4D4D4D",
    ctrl = "#646464",
    white = "#FFFFFF",
}

-- bracket background: set_alpha $BACKGROUND_DIM 0xCC
sb.BRACKET = "#000000CC"
-- hover REPLACES an element's fill, so a bracket's hover must itself be an opaque-ish dark
sb.BRACKET_HOVER = "#2A2A2AE6"
sb.BG_HEIGHT = 34 -- BG_HEIGHT
sb.INNER_HEIGHT = 26 -- bracket_default_styles background.height
sb.PAD = 10 -- DEFAULT_ICON_PADDING
-- hover/hit area of buttons inside a bracket: smaller than the bracket so the highlight
-- never touches the pill edge (34 - 26 = 4pt inset on each side)
sb.HIT = 26

-- Nerd-font glyph from codepoint
function sb.g(cp: number): string
    return utf8.char(cp)
end

-- label: "$FONT_FACE:EXTRABOLD:14.0"
function sb.text(props)
    props.font = props.font or sb.FONT
    props.size = props.size or 14
    props.weight = props.weight or "heavy"
    props.color = props.color or sb.c.fg
    return ui.text(props)
end

-- nerd-font icon: "$FONT_FACE:EXTRABOLD:17.0"
-- Uses the Propo variant (icons keep their real width) and wraps the glyph in a
-- frame wider than the glyph so it is never clipped on the left/right edges.
function sb.icon(cp: number, props)
    props = props or {}
    local size = props.size or 17
    local frame = props.frame or math.ceil(size * 1.35)
    props.frame = nil
    local dx, dy = props.dx, props.dy
    props.dx, props.dy = nil, nil
    props.text = sb.g(cp)
    props.size = size
    props.font = props.font or sb.ICON_FONT
    return ui.stack{ w = frame, h = math.ceil(size * 1.4), dx = dx, dy = dy, align = "center", sb.text(props) }
end

-- SF symbol (sketchybar used SF private-use glyphs; ui.symbol is the native equivalent)
function sb.symbol(name: string, props)
    props = props or {}
    props.name = name
    props.size = props.size or 15
    props.weight = props.weight or "bold"
    props.color = props.color or sb.c.fg
    return ui.symbol(props)
end

-- Bar orientation. Every widget calls sb.setup(ctx) at the top of render(); afterwards
-- sb.V is true on a left/right (vertical) bar and the helpers below lay out along it.
sb.V = false

function sb.setup(ctx)
    local style = ctx.data.bar and ctx.data.bar.style
    sb.V = style ~= nil and style.vertical == true
    return sb.V
end

-- row on a horizontal bar, column on a vertical one
function sb.line(props)
    return if sb.V then ui.column(props) else ui.row(props)
end

-- horizontal gap regardless of bar orientation (popout panels, badges, chips)
function sb.hspace(n: number)
    return ui.box{ w = n, h = 1 }
end

-- gap along the bar axis
function sb.space(n: number)
    return if sb.V then ui.box{ w = 1, h = n } else ui.box{ w = n, h = 1 }
end

-- A sketchybar "bracket": dark rounded capsule (corner_radius 17, thickness 34)
-- horizontal bar: a 34pt-tall row · vertical bar: a 34pt-wide column
function sb.bracket(props)
    if sb.V then
        props.w = props.w or sb.BG_HEIGHT
    else
        props.h = props.h or sb.BG_HEIGHT
    end
    props.radius = props.radius or sb.BG_HEIGHT / 2
    props.fill = props.fill or sb.BRACKET
    props.gap = props.gap or 0
    return sb.line(props)
end

-- Inner bracket: grey 0xff646464, 1pt white border, height 26.
-- In sketchybar the outer bracket (black 0xCC) is drawn over it, so what you
-- actually see is grey/white at ~20% strength. Reproduce that with alpha 0x33.
function sb.inner(props)
    if sb.V then
        props.w = props.w or sb.INNER_HEIGHT
    else
        props.h = props.h or sb.INNER_HEIGHT
    end
    props.radius = props.radius or sb.INNER_HEIGHT / 2
    props.fill = props.fill or "#64646433"
    props.border = props.border or "#FFFFFF33"
    props.borderWidth = props.borderWidth or 1
    props.gap = props.gap or 0
    return sb.line(props)
end

-- hover/click capsule inside a bracket (sb.HIT thick, so it never touches the pill edge)
function sb.hit(props, color: string?)
    if sb.V then
        props.w = props.w or sb.HIT
    else
        props.h = props.h or sb.HIT
    end
    props.radius = props.radius or sb.HIT / 2
    props.gap = props.gap or 0
    return sb.line(sb.hoverable(props, color))
end

-- hover feedback similar to animation.sh hover_border (border flashes accent)
function sb.hoverable(props, color: string?)
    props.hover = props.hover or "#FFFFFF14"
    props.hoverAnimate = props.hoverAnimate or 0.15
    props.cursor = props.cursor or "pointer"
    if color then
        props.hoverScale = props.hoverScale or 1.04
    end
    return props
end

-- graph like `sketchybar --add graph name q 30`
function sb.graph(values: { number }, w: number, h: number, color: string, fillAlpha: string)
    if #values < 2 then
        return ui.box{ w = w, h = h }
    end
    local last = #values - 1
    local pts = {}
    for i, v in values do
        pts[#pts + 1] = string.format("%s%d %.2f", if i == 1 then "M" else "L", i - 1, 100 - math.clamp(v, 0, 100))
    end
    local stroke = table.concat(pts, " ")
    return ui.stack{ w = w, h = h,
        ui.path{ w = w, h = h, viewBox = { 0, 0, last, 100 },
            d = stroke .. string.format(" L%d 100 L0 100 Z", last), fill = color .. fillAlpha },
        ui.path{ w = w, h = h, viewBox = { 0, 0, last, 100 }, d = stroke, border = color, borderWidth = 1.5 } }
end

-- keeps a rolling 30-sample history in ctx.state; a new sample is pushed when `tick` changes
function sb.history(ctx, key: string, value: number?, tick: any, samples: number?): { number }
    samples = samples or 30
    ctx.state.hist = ctx.state.hist or {}
    local h = ctx.state.hist[key]
    if not h then
        h = { list = {}, at = nil }
        ctx.state.hist[key] = h
    end
    if value ~= nil and tick ~= h.at then
        h.at = tick
        h.list[#h.list + 1] = value
        while #h.list > samples do
            table.remove(h.list, 1)
        end
    end
    return h.list
end

return sb
