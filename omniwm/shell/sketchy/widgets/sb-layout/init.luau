-- Sketchy: layout_bracket — OmniWM version of aerospace_layout.sh
--
-- Shows an icon for the focused workspace's layout engine (niri | dwindle), or "float" when
-- the focused window is floating.
--   Left click   : switch workspace layout niri <-> dwindle
--   Right click  : toggle focused window floating
--   Scroll       : cycle-size forward / backward (niri column width)
--
-- The bar feed does not expose the workspace layout, so the widget resolves it from:
--   1. ctx.data.island.navigation.layout   (when OmniWM provides it)
--   2. a value pushed from outside:  omniwmctl shell trigger sb-layout layout <niri|dwindle> [workspace]
--   3. what this widget last set (persisted in omniwm.store per workspace)
--   4. DEFAULT (settings.toml: defaultLayoutType = "niri")

local sb = require("../lib/sb")
local c = sb.c

local DEFAULT = "niri"
local SYMBOL = {
    niri = "rectangle.split.3x1", -- scrolling columns
    dwindle = "square.split.2x2", -- binary split
    float = "macwindow.on.rectangle",
}

local function focused(bar: Bar): (BarWorkspace?, BarItem?)
    for _, ws in ipairs(bar.workspaces) do
        if ws.focused then
            for _, item in ipairs(ws.windows) do
                if item.focused then
                    return ws, item
                end
            end
            return ws, nil
        end
    end
    return nil, nil
end

local function storeKey(name: string): string
    return "layout:" .. name
end

local function remembered(name: string): string?
    local ok, value = pcall(omniwm.store.get, storeKey(name))
    if ok and (value == "niri" or value == "dwindle") then
        return value
    end
    return nil
end

local function remember(name: string, layout: string)
    pcall(omniwm.store.set, storeKey(name), layout)
end

local function layoutOf(ctx, ws: BarWorkspace?): string
    local island = ctx.data.island
    local nav = island and island.navigation
    if nav and nav.layout and (ws == nil or nav.workspace == ws.id or nav.name == ws.name) then
        return nav.layout
    end
    if ws == nil then
        return DEFAULT
    end
    return (ctx.state.layouts and ctx.state.layouts[ws.name]) or remembered(ws.name) or DEFAULT
end

local function setLayout(ctx, ws: BarWorkspace?, layout: string)
    if ws == nil then
        return
    end
    ctx.state.layouts = ctx.state.layouts or {}
    ctx.state.layouts[ws.name] = layout
    remember(ws.name, layout)
end

-- `omniwmctl shell trigger sb-layout layout dwindle [workspace-name]`
function trigger(ctx: Context, event)
    if event.name ~= "layout" or event.value == nil then
        return
    end
    local value = tostring(event.value)
    local layout, name = string.match(value, "^(%a+)%s*(.*)$")
    if layout ~= "niri" and layout ~= "dwindle" then
        return
    end
    local ws = nil
    if name ~= nil and name ~= "" then
        ws = { name = name }
    else
        ws = focused(ctx.data.bar)
    end
    setLayout(ctx, ws, layout)
end

function render(ctx: Context)
    local ws, item = focused(ctx.data.bar)
    local layout = layoutOf(ctx, ws)
    local floating = item ~= nil and item.floating
    local shown = if floating then "float" else layout
    local nextLayout = if layout == "niri" then "dwindle" else "niri"

    sb.setup(ctx)
    return sb.bracket(sb.hoverable({
        hover = sb.BRACKET_HOVER,
        h = sb.BG_HEIGHT,
        help = "Layout: " .. layout .. "\nClick: switch to " .. nextLayout
            .. " · Right-click: toggle floating · Scroll: resize column",
        onClick = function(ctx)
            omniwm.run("set-workspace-layout " .. nextLayout)
            setLayout(ctx, ws, nextLayout)
        end,
        onRightClick = "toggle-focused-window-floating",
        onScroll = function(_, event)
            omniwm.run(if (event.dy or 0) > 0 then "cycle-size forward" else "cycle-size backward")
        end,
        -- icon only, in a perfect circle (w == h == BG_HEIGHT, radius = h / 2)
        w = sb.BG_HEIGHT,
        ui.stack{ w = sb.BG_HEIGHT, h = sb.BG_HEIGHT, align = "center",
            sb.symbol(SYMBOL[shown] or SYMBOL.niri, { size = 15, color = if floating then c.yellow else c.fg,
                animate = 0.2 }) },
    }))
end
