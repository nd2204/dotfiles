-- Sketchy override of OmniWM's `hidden-bar-menu`: the menu of a system tray item.
-- While the bar overlaps the menu bar the native status items are hidden, so OmniWM reads the
-- item's menu through Accessibility (ctx.data.hiddenBar.menu) and asks this widget to draw it.
-- Rows: "hidden-bar-menu <id>" runs an item / opens a submenu; backID returns to the parent page.

local sb = require("../lib/sb")
local c = sb.c

local ROW = 26 -- row height (hover capsule)
local SEP = 9 -- separator height
local PAD = 8 -- panel padding
local MUTED = "#A89984"
local DISABLED = "#665C54"

function render(ctx: Context)
    return ui.row{}
end

local function row(item: HiddenBarMenuRow, w: number)
    if item.separator then
        return ui.stack{ w = w, h = SEP, ui.box{ w = w - 12, h = 1, fill = "#FFFFFF1A" } }
    end
    local enabled = item.enabled
    local color = if enabled then c.fg else DISABLED
    local cells = { key = item.id, w = w, h = ROW, gap = 0, radius = ROW / 2,
        hover = if enabled then "#FFFFFF1A" else nil, hoverAnimate = 0.12,
        cursor = if enabled then "pointer" else nil,
        onClick = if enabled then "hidden-bar-menu " .. item.id else nil,
        sb.hspace(8),
        -- check / radio mark column
        ui.stack{ w = 14, h = ROW,
            if item.mark ~= "" then sb.text{ text = item.mark, size = 11, color = if enabled then c.green else DISABLED }
                else nil },
        sb.hspace(4),
        sb.text{ text = item.title, size = 12, color = color, maxWidth = w - 120, grow = 1 },
        ui.box{ grow = 1, h = 1 } }
    if item.shortcut ~= "" then
        cells[#cells + 1] = sb.text{ text = item.shortcut, size = 11, weight = "bold",
            color = if enabled then MUTED else DISABLED, maxWidth = 80 }
        cells[#cells + 1] = sb.hspace(6)
    end
    cells[#cells + 1] = if item.submenu then sb.symbol("chevron.right", { size = 9, color = color, w = 10 })
        else ui.box{ w = 10, h = 1 }
    cells[#cells + 1] = sb.hspace(8)
    return ui.row(cells)
end

function popout(ctx: Context)
    local hidden = ctx.data.hiddenBar
    local page = hidden and hidden.menu
    local width = math.min(320, if hidden and hidden.maxWidth > 0 then hidden.maxWidth else 320)
    local inner = width - PAD * 2
    local rows = { w = width, pad = PAD, gap = 0, center = false, scroll = true,
        fill = c.black1, radius = 14, border = c.grey, borderWidth = 1, shadow = "#000000AA", shadowRadius = 14 }
    local height = PAD * 2

    if not page then
        rows[#rows + 1] = ui.row{ w = inner, h = ROW, sb.hspace(8),
            sb.text{ text = "Unavailable", size = 12, color = MUTED } }
        height += ROW
    else
        if page.backID and page.backID ~= "" then
            rows[#rows + 1] = ui.row{ w = inner, h = ROW, gap = 0, radius = ROW / 2, cursor = "pointer",
                hover = "#FFFFFF1A", hoverAnimate = 0.12, onClick = "hidden-bar-menu " .. page.backID,
                sb.hspace(8),
                sb.symbol("chevron.left", { size = 10, color = c.aqua, w = 14 }),
                sb.hspace(4),
                sb.text{ text = "Back", size = 12, color = c.aqua } }
            height += ROW
        end
        if page.title ~= "" then
            -- page title, like a sketchy panel header
            rows[#rows + 1] = ui.row{ w = inner, h = ROW + 2, gap = 0,
                sb.hspace(8),
                sb.text{ text = page.title, size = 13, maxWidth = inner - 16 } }
            rows[#rows + 1] = ui.stack{ w = inner, h = SEP, ui.box{ w = inner - 12, h = 1, fill = c.grey } }
            height += ROW + 2 + SEP
        end
        for _, item in page.rows do
            rows[#rows + 1] = row(item, inner)
            height += if item.separator then SEP else ROW
        end
        if #page.rows == 0 then
            rows[#rows + 1] = ui.row{ w = inner, h = ROW, sb.hspace(8),
                sb.text{ text = "No menu items available", size = 12, color = MUTED } }
            height += ROW
        end
    end
    rows.h = math.min(height, if hidden and hidden.maxHeight > 0 then hidden.maxHeight else height)
    return ui.column(rows)
end
