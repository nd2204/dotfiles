-- Sketchy: Wi-Fi pill — icon only, click opens the Wi-Fi panel (lib/panels.luau)

local panels = require("../lib/panels")

function render(ctx: Context)
    local w = panels.wifiData(ctx)
    local symbol, color = panels.wifiLook(w)
    return panels.circle(symbol, color, { help = if w and w.ssid then w.ssid else "Wi-Fi" })
end

function popout(ctx: Context)
    return panels.wifi(ctx)
end
