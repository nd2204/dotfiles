-- Sketchy: system tray — menu bar extras of other apps (OmniWM Hidden Bar data)
--   bar   : round pill with a chevron + count badge
--   click : popout grid of the status item icons; clicking one presses it ("hidden-bar activate")
-- Needs [profiles.<name>.hiddenBar] enabled = true (OmniWM then hides the native items).

local sb = require("../lib/sb")
local panels = require("../lib/panels")
local c = sb.c

local CELL = sb.HIT -- 26pt hit area per icon
local COLUMNS = 6

local function items(ctx): { HiddenBarItem }
    local hidden = ctx.data.hiddenBar
    if not hidden or not hidden.enabled then
        return {}
    end
    return hidden.items
end

function render(ctx: Context)
    local hidden = ctx.data.hiddenBar
    local list = items(ctx)
    local count = #list
    local enabled = hidden ~= nil and hidden.enabled
    local help = if not enabled then "System tray: enable Hidden Bar for this profile"
        elseif count == 0 then "System tray: no items"
        else string.format("System tray · %d item%s", count, if count == 1 then "" else "s")

    local pill = panels.circle("chevron.left", if count > 0 then c.fg else c.grey1, { size = 13, help = help,
        key = "sb-tray" })
    if count == 0 then
        return pill
    end
    -- small count badge on the top-right of the pill
    return ui.stack{ w = sb.BG_HEIGHT, h = sb.BG_HEIGHT,
        pill,
        ui.row{ align = "topTrailing", dx = 1, dy = -1, h = 13, gap = 0, radius = 6.5, fill = c.aqua,
            decorative = true,
            sb.hspace(3),
            ui.text{ text = tostring(count), font = sb.FONT, size = 9, weight = "heavy", color = c.black0 },
            sb.hspace(3) } }
end

local function glyph(item: HiddenBarItem)
    if item.image then
        local scale = math.min(1, 18 / math.max(item.h, 1))
        return ui.image{ image = item.image, w = item.w * scale, h = item.h * scale }
    end
    return sb.symbol("app.dashed", { size = 14, color = "#A89984" })
end

function popout(ctx: Context)
    local hidden = ctx.data.hiddenBar
    local list = items(ctx)
    local W = 0
    local rows = {}

    if not hidden or not hidden.enabled then
        return panels.panel(260, {
            panels.header(260, "menubar.rectangle", c.aqua, "System Tray"),
            panels.caption("Hidden Bar is off for this profile.", { size = 12 }),
            panels.caption("Settings › Workspace Bar › Hidden Bar", { size = 11 }) })
    end
    if #list == 0 then
        return panels.panel(240, {
            panels.header(240, "menubar.rectangle", c.aqua, "System Tray"),
            panels.caption("No menu bar items", { size = 12 }) })
    end

    -- lay icons out in rows of COLUMNS; cells widen for wide items (e.g. text status items)
    local line = { gap = 4 }
    local lineW, maxLineW = 0, 0
    for index, item in ipairs(list) do
        local scale = math.min(1, 18 / math.max(item.h, 1))
        local w = math.max(CELL, math.ceil(item.w * scale) + 10)
        line[#line + 1] = ui.stack{ key = item.id, w = w, h = CELL, radius = CELL / 2, cursor = "pointer",
            help = item.name, hover = "#FFFFFF1F", hoverAnimate = 0.15, pressScale = 0.92,
            onClick = "hidden-bar activate " .. item.id,
            glyph(item) }
        lineW += w + 4
        if index % COLUMNS == 0 or index == #list then
            rows[#rows + 1] = ui.row(line)
            maxLineW = math.max(maxLineW, lineW - 4)
            line, lineW = { gap = 4 }, 0
        end
    end
    W = math.max(220, maxLineW + 20 + panels.PAD * 2)

    local section = { panels.caption(string.format("%d ITEMS", #list)) }
    for _, row in rows do
        section[#section + 1] = row
    end
    return panels.panel(W, {
        panels.header(W, "menubar.rectangle", c.aqua, "System Tray"),
        panels.section(W, section, { gap = 6 }),
    })
end
