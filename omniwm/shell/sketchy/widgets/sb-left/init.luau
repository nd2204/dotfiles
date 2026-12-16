-- Sketchy: left_bracket = Logo + spaces + active window (front_app, sketchybarrc-laptop)

local sb = require("../lib/sb")
local c = sb.c

local function logo()
    -- icon 󰀵, green, 20pt, padding_left 4
    -- round 26x26 hit area (inset 4pt inside the 34pt bracket); glyph centred and nudged like icon.y_offset=2
    -- ui.stack (not ui.box): stack centres its child, box pins it to the leading edge
    return ui.stack(sb.hoverable({ w = sb.HIT, h = sb.HIT, radius = sb.HIT / 2,
        align = "center",
        help = "Apple Menu",
        onClick = "menu apple", -- native Apple menu, same action as the default apple-menu widget
        popout = false,
        -- SF Symbol instead of Nerd glyph 󰀵: the Propo glyph's ink is offset inside its advance,
        -- which made it impossible to centre reliably.
        sb.symbol("apple.logo", { size = 18, w = 18, h = 18, weight = "bold", color = c.green, dy = -1 }),
    }, c.green))
end

-- Workspaces, celestial-style:
--   * each workspace = shape marker + icons of its apps
--   * focused workspace: random Material shape, sliding green indicator behind it
--   * occupied: small square, empty: small circle
local CELL = 22 -- marker cell / indicator height (inside the 26pt inner bracket)
local SLOT = 20 -- per-app icon slot
local ICON = 16 -- app icon size
local GAP = 2 -- gap between workspaces
local TAIL = 4 -- right padding after the last icon of a workspace
-- workspace label: its name/number instead of the morphing shape
-- focused: dark on the green indicator · occupied: fg · empty: grey
local LABEL_SIZE = 12

local function marker(ctx, ws: BarWorkspace, occupied: boolean): (any, number)
    local focused = ws.focused
    local color = if focused then c.black0 elseif occupied then c.fg else c.grey1
    if sb.V then
        -- vertical bar: fixed square cell, long names clipped to 2 characters
        local short = if (utf8.len(ws.name) or 0) > 2 then string.sub(ws.name, 1, (utf8.offset(ws.name, 3) or 3) - 1)
            else ws.name
        return ui.stack{ w = CELL, h = CELL,
            sb.text{ text = short, size = LABEL_SIZE, color = color, animate = 0.2 } }, CELL
    end
    local textW = ctx.format.measure(ws.name, { font = sb.FONT, size = LABEL_SIZE, weight = "heavy" })
    local w = math.max(CELL, math.ceil(textW) + 10)
    return ui.stack{ w = w, h = CELL,
        sb.text{ text = ws.name, size = LABEL_SIZE, color = color, animate = 0.2 } }, w
end

local function appIcon(item: BarItem, wsFocused: boolean)
    local icon = { key = item.id, w = SLOT, h = SLOT, radius = SLOT / 2,
        hover = "#FFFFFF1A", hoverScale = 1.12, animate = 0.15,
        target = "window " .. item.id, menu = true, preview = true, drag = true,
        help = if item.count > 1 then string.format("%s (%d)", item.name, item.count) else item.name,
        onClick = "window focus " .. item.id,
        ui.icon{ window = item.id, placeholder = "app.dashed", w = ICON, h = ICON,
            opacity = if item.focused then 1 elseif wsFocused then 0.85 else 0.55,
            scale = if item.focused then 1.08 else 1 },
    }
    if item.count > 1 then
        icon[#icon + 1] = ui.row{ align = "topTrailing", dx = 2, dy = -1, h = 10, radius = 5, fill = c.aqua,
            sb.hspace(2),
            ui.text{ text = tostring(item.count), font = sb.FONT, size = 8, weight = "heavy", color = c.black0 },
            sb.hspace(2) }
    end
    return ui.stack(icon)
end

local function workspaceCell(ctx, ws: BarWorkspace): (any, number, boolean)
    local occupied = #ws.windows > 0
    local row = { key = ws.id, gap = 0, radius = CELL / 2, cursor = "pointer",
        w = if sb.V then CELL else nil, h = if sb.V then nil else CELL,
        hover = if ws.focused then nil else "#FFFFFF10",
        onClick = "switch-workspace " .. ws.id,
        target = "workspace " .. ws.id, drop = true, menu = true,
        help = "Workspace " .. ws.name,
        animate = "spatial" }
    local label, labelW = marker(ctx, ws, occupied)
    row[1] = label
    local length = labelW
    for _, item in ipairs(ws.windows) do
        row[#row + 1] = appIcon(item, ws.focused)
        length += SLOT
    end
    if occupied then
        row[#row + 1] = sb.space(TAIL)
        length += TAIL
    end
    return sb.line(row), length, occupied
end

local function spaces(ctx)
    local bar = ctx.data.bar
    local cells = { gap = GAP }
    local offset, active = 0, nil
    local focusedId = nil
    -- option "hideEmpty": skip workspaces with no windows (the focused one always stays)
    local hideEmpty = (ctx.data.settings or {}).hideEmpty == true
    for _, ws in ipairs(bar.workspaces) do
        local hidden = hideEmpty and not ws.focused and #ws.windows == 0
        if not hidden and (bar.island == "all" or ws.focused == (bar.island == "active")) then
            local node, length = workspaceCell(ctx, ws)
            if ws.focused then
                active = { start = offset, length = length }
                focusedId = ws.id
            end
            cells[#cells + 1] = node
            offset += length + GAP
        end
    end
    ctx.state.focusedId = focusedId

    local total = math.max(0, offset - GAP)
    local layers = if sb.V then { w = CELL, h = total } else { w = total, h = CELL }
    if active then
        -- sliding indicator (celestial workspaceGroup backdrop), slides along the bar axis
        layers[#layers + 1] = if sb.V
            then ui.box{ key = "indicator", align = "top", dy = active.start,
                w = CELL, h = active.length, radius = CELL / 2, fill = c.green, animate = "spatial", trail = true }
            else ui.box{ key = "indicator", align = "leading", dx = active.start,
                w = active.length, h = CELL, radius = CELL / 2, fill = c.green, animate = "spatial", trail = true }
    end
    cells.align = if sb.V then "top" else "leading"
    layers[#layers + 1] = sb.line(cells)
    return sb.inner{ sb.space(2), ui.stack(layers), sb.space(2) }
end

-- keep at most `limit` characters (UTF-8 aware); longer text ends with "…"
local function ellipsis(text: string, limit: number): string
    local length = utf8.len(text)
    if length == nil or length <= limit then
        return text
    end
    local cut = utf8.offset(text, limit + 1)
    return string.gsub(string.sub(text, 1, (cut or #text + 1) - 1), "%s+$", "") .. "…"
end

-- front_app -> active window: app icon + focused window title (falls back to the app name)
-- click: app menu when OmniWM hides the native menu bar, otherwise the window switcher
local function frontApp(ctx)
    local data = ctx.data
    local name = data.app or ""
    if name == "" then
        return sb.space(10)
    end
    local full = if data.title ~= nil and data.title ~= "" then data.title else name
    local limit = math.max(1, math.floor(tonumber((data.settings or {}).titleMaxLength) or 10))
    local title = ellipsis(full, limit)
    local help = if full ~= name then name .. " — " .. full else name
    -- OmniWM hides the native menu bar while the bar overlaps it (style.hidesMenuBar):
    -- left click then opens the app's own menus (File, Edit, …) like the default app-menu widget,
    -- right click opens the window switcher. Otherwise left click is the window switcher.
    local hidesMenuBar = data.bar.style ~= nil and data.bar.style.hidesMenuBar == true
    local click = if hidesMenuBar then "menu app" else "open-command-palette windows"
    local rightClick = if hidesMenuBar then "open-command-palette windows" else nil
    help ..= if hidesMenuBar then "\nClick: app menu · Right-click: windows" else "\nClick: windows"
    if sb.V then
        -- vertical bar: app icon only, title in the tooltip
        return sb.line{ gap = 0,
            sb.space(4),
            ui.stack(sb.hoverable({ w = sb.HIT, h = sb.HIT, radius = sb.HIT / 2, align = "center", popout = false,
                onClick = click, onRightClick = rightClick, help = help,
                ui.icon{ app = data.bundle, w = 18, h = 18, placeholder = "app.dashed" } })),
        }
    end
    return ui.row{ gap = 0,
        sb.space(4),
        ui.row(sb.hoverable({ gap = 0, h = sb.HIT, radius = sb.HIT / 2, popout = false,
            onClick = click,
            onRightClick = rightClick,
            help = help,
            sb.space(6),
            ui.icon{ app = data.bundle, w = 18, h = 18, placeholder = "app.dashed" }, -- real app icon
            sb.space(6),
            sb.text{ text = title, size = 13, dy = 1, animate = 0.2 },
            sb.space(10),
        })),
    }
end

function render(ctx: Context)
    sb.setup(ctx)
    return sb.bracket{
        sb.space(4),
        logo(),
        sb.space(2),
        spaces(ctx),
        frontApp(ctx),
        sb.space(4),
    }
end
