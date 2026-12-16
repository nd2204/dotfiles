-- Sketchy: current LAN IPv4
-- The value is pushed from outside by scripts/push-ip.sh (LaunchAgent sketchy-push-ip, nix/home/omniwm.nix):
--   omniwmctl shell set ipv4 <addr>     -> ctx.data.vars.ipv4
--   omniwmctl shell set ipv4_if <iface> -> ctx.data.vars.ipv4_if
-- Click: copy the address to the clipboard.

local sb = require("../lib/sb")
local c = sb.c

local COPIED_FOR = 1.5 -- seconds the "copied" tick stays visible

function render(ctx: Context)
    local vars = ctx.data.vars or {}
    local ip = vars.ipv4
    local has = ip ~= nil and ip ~= ""
    local copied = ctx.state.copied == true
    local vertical = sb.setup(ctx)
    -- vertical bar: only the last octet fits (".145"); the full address is in the tooltip
    local label = if not has then "—"
        elseif vertical then "." .. (string.match(ip, "(%d+)$") or ip)
        else ip

    return sb.bracket{
        sb.space(4),
        sb.hit({ popout = false,
            help = if has then ("IPv4 " .. ip .. " · " .. (vars.ipv4_if or "?") .. "\nClick to copy")
                else "No IPv4 address",
            onClick = function(ctx)
                if not has then
                    return
                end
                omniwm.clipboard.copy(ip)
                ctx.state.copied = true
                omniwm.after(COPIED_FOR, function()
                    ctx.state.copied = false
                end)
            end,
            sb.space(if vertical then 6 else 8),
            ui.stack{ w = if vertical then sb.HIT else 18, h = if vertical then 18 else sb.HIT, align = "center",
                sb.symbol(if copied then "checkmark" else "network", { size = 14,
                    color = if copied then c.green elseif has then c.aqua else c.grey1, animate = 0.2 }) },
            sb.space(if vertical then 2 else 6),
            sb.text{ text = label, size = if vertical then 10 else 13, dy = if vertical then 0 else 1,
                color = if has then c.fg else c.grey1 },
            sb.space(if vertical then 6 else 10),
        }),
        sb.space(4),
    }
end
