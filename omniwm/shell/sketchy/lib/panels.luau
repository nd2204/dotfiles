-- Sketchy: popout panels for the right bracket (wifi · volume · battery · control center)
-- Visual language = sketchybar popups: solid dark card, 1px grey border, JetBrainsMono heavy,
-- inner "brackets" (translucent grey capsules) for sections, gruvbox accents.

local sb = require("./sb")
local c = sb.c

local P = {}

P.W = 300 -- default panel width
P.CC_W = 320 -- control center width
P.PAD = 14

local MUTED = "#A89984"
local SECTION_FILL = "#64646433"
local SECTION_BORDER = "#FFFFFF1A"
local HOVER = "#FFFFFF14"

local function inner(w: number): number
    return w - P.PAD * 2
end

local function unit(v: number?): number
    if v == nil then
        return 0
    end
    return math.clamp(if v > 1 then v / 100 else v, 0, 1)
end

local function pct(v: number): string
    return string.format("%d%%", math.floor(v * 100 + 0.5))
end

---------------------------------------------------------------------------
-- primitives
---------------------------------------------------------------------------

function P.panel(w: number, children)
    local props = { w = w, pad = P.PAD, gap = 10, center = false, fill = c.black1, radius = 14,
        border = c.grey, borderWidth = 1, shadow = "#000000AA", shadowRadius = 14 }
    for i, child in children do
        props[i] = child
    end
    return ui.column(props)
end

function P.caption(text: string, props)
    props = props or {}
    props.text = text
    props.size = props.size or 11
    props.weight = props.weight or "bold"
    props.color = props.color or MUTED
    return sb.text(props)
end

-- panel title: coloured icon · TITLE · (trailing)
function P.header(w: number, symbol: string, color: string, title: string, trailing)
    local row = { w = inner(w), gap = 8,
        sb.symbol(symbol, { size = 15, color = color }),
        sb.text{ text = title, size = 15 },
        ui.box{ grow = 1, h = 1 } }
    if trailing then
        row[#row + 1] = trailing
    end
    return ui.row(row)
end

-- inner bracket: translucent grey card holding a group of rows
function P.section(w: number, children, props)
    props = props or {}
    local section = { w = inner(w), pad = 10, gap = 8, center = false, radius = 12,
        fill = SECTION_FILL, border = SECTION_BORDER, borderWidth = 1 }
    for k, v in props do
        section[k] = v
    end
    for i, child in children do
        section[i] = child
    end
    return ui.column(section)
end

-- label ............ value
function P.kv(w: number, label: string, value: string, color: string?)
    return ui.row{ w = w, gap = 6,
        P.caption(label, { size = 12 }),
        ui.box{ grow = 1, h = 1 },
        sb.text{ text = value, size = 12, color = color or c.fg } }
end

-- small round icon button
function P.iconButton(symbol: string, onClick, color: string?, active: boolean?, help: string?)
    return ui.stack{ w = 26, h = 26, radius = 13, cursor = "pointer", help = help,
        fill = if active then (color or c.green) .. "33" else "#FFFFFF0D",
        hover = if active then (color or c.green) .. "55" else "#FFFFFF24",
        hoverAnimate = 0.15, pressScale = 0.9, onClick = onClick,
        sb.symbol(symbol, { size = 12, color = color or c.fg }) }
end

-- capsule text button (e.g. "Wi-Fi Settings ›")
function P.button(w: number, text: string, symbol: string, onClick, color: string?)
    return ui.row{ w = w, h = 28, gap = 8, radius = 14, cursor = "pointer",
        fill = "#FFFFFF0D", border = SECTION_BORDER, borderWidth = 1,
        hover = "#FFFFFF24", hoverAnimate = 0.15, pressScale = 0.97, onClick = onClick,
        sb.hspace(4),
        sb.symbol(symbol, { size = 12, color = color or c.aqua }),
        sb.text{ text = text, size = 12 },
        ui.box{ grow = 1, h = 1 },
        sb.symbol("chevron.right", { size = 10, color = MUTED }),
        sb.hspace(6) }
end

-- capsule meter (like sketchybar slider bars)
function P.meter(w: number, h: number, value: number, color: string)
    local v = math.clamp(value, 0, 1)
    return ui.stack{ w = w, h = h, radius = h / 2, fill = "#FFFFFF14",
        ui.box{ align = "leading", w = math.max(h, w * v), h = h, radius = h / 2, fill = color,
            opacity = if v <= 0 then 0 else 1, animate = 0.25 } }
end

-- [icon] ━━━━━━━━━━━○ 42%
function P.sliderRow(w: number, key: string, symbol: string, color: string, value: number, onChange,
    onIcon, iconHelp: string?)
    local icon = ui.stack{ w = 24, h = 24, radius = 12, cursor = if onIcon then "pointer" else nil,
        hover = if onIcon then HOVER else nil, onClick = onIcon, help = iconHelp,
        sb.symbol(symbol, { size = 13, color = color }) }
    return ui.row{ w = w, gap = 8,
        icon,
        ui.slider{ key = key, w = w - 24 - 46 - 16, h = 14, value = value, color = color, onChange = onChange },
        sb.text{ text = pct(value), size = 12, reserve = "100%", w = 46 } }
end

-- wifi strength drawn as 4 ascending bars (sketchy look, no SF glyph)
function P.signalBars(level: number, color: string)
    local bars = { gap = 2, h = 16, align = "bottom" }
    for i = 1, 4 do
        bars[i] = ui.box{ w = 4, h = 4 + i * 3, radius = 1.5, align = "bottom",
            fill = if i <= level then color else "#FFFFFF1F" }
    end
    return ui.row(bars)
end

local function rssiLevel(rssi: number?): number
    if not rssi then
        return 0
    elseif rssi >= -55 then
        return 4
    elseif rssi >= -65 then
        return 3
    elseif rssi >= -75 then
        return 2
    end
    return 1
end

local function rssiQuality(rssi: number): string
    if rssi >= -60 then
        return "Excellent"
    elseif rssi >= -70 then
        return "Good"
    end
    return if rssi >= -80 then "Fair" else "Weak"
end

local function duration(minutes: number): string
    return string.format("%dh %02dm", minutes // 60, minutes % 60)
end

local function setVolume(_, event)
    if event.value then
        omniwm.run(string.format("volume set %d", math.round(event.value * 100)))
    end
end

---------------------------------------------------------------------------
-- shared look tables (also used by the bar icons in sb-right)
---------------------------------------------------------------------------

function P.volumeSymbol(v: number, muted: boolean?): string
    if muted or v <= 0 then
        return "speaker.slash.fill"
    elseif v < 34 then
        return "speaker.wave.1.fill"
    elseif v < 67 then
        return "speaker.wave.2.fill"
    end
    return "speaker.wave.3.fill"
end

-- battery.sh icon/color table
function P.batteryLook(p: number, charging: boolean): (string, string)
    if charging then
        return "battery.100percent.bolt", c.yellow
    elseif p >= 80 then
        return "battery.100percent", c.green
    elseif p >= 70 then
        return "battery.75percent", c.aqua
    elseif p >= 40 then
        return "battery.50percent", c.yellow
    elseif p >= 10 then
        return "battery.25percent", c.orange
    end
    return "battery.0percent", c.red
end

-- Effective Wi-Fi state. macOS 26 hides association info from CoreWLAN, so OmniWM's
-- ctx.data.wifi can report connected = false while the Mac is online over Wi-Fi.
-- scripts/push-ip.sh pushes what the shell can still see into ctx.data.vars:
--   ipv4_if (interface carrying the IPv4), wifi_if (the Wi-Fi device),
--   wifi_rssi / wifi_channel / wifi_band / wifi_security (from system_profiler)
-- and this merges them over the provider data.
function P.wifiData(ctx)
    local src = ctx.data.wifi
    local vars = ctx.data.vars or {}
    local viaWifi = vars.wifi_if ~= nil and vars.wifi_if ~= "" and vars.ipv4_if == vars.wifi_if
    if src == nil and not viaWifi then
        return nil
    end
    -- copy field by field: ctx.data is a read-only proxy
    local w = { power = src and src.power, connected = src and src.connected, ssid = src and src.ssid,
        rssi = src and src.rssi, band = src and src.band, channel = src and src.channel,
        security = src and src.security, location = if src then src.location else "authorized" }
    if viaWifi then
        w.connected = true
        w.power = true
        w.rssi = w.rssi or tonumber(vars.wifi_rssi)
        w.channel = w.channel or tonumber(vars.wifi_channel)
        w.band = w.band or vars.wifi_band
        w.security = w.security or vars.wifi_security
        w.ip = vars.ipv4
        w.device = vars.wifi_if
    end
    return w
end

-- connected if the provider says so, or if it reports a network name / signal
function P.wifiConnected(wifi): boolean
    return wifi ~= nil and (wifi.connected == true or wifi.ssid ~= nil or wifi.rssi ~= nil)
end

function P.wifiLook(wifi): (string, string)
    if wifi == nil then
        return "wifi", MUTED -- no data yet (provider still starting)
    elseif P.wifiConnected(wifi) then
        return "wifi", c.aqua
    elseif wifi.power == false then
        return "wifi.slash", c.grey1
    end
    return "wifi.exclamationmark", MUTED
end

local function batteryStatus(ctx): string
    local power = ctx.data.power or {}
    if power.charged then
        return "Fully charged"
    elseif ctx.data.charging then
        return "Charging"
    elseif power.source == "ac" then
        return "Not charging"
    end
    return "On battery"
end

-- round bar pill (w == h == BG_HEIGHT) holding one symbol; opens the widget's popout
function P.circle(symbol: string, color: string, props)
    props = props or {}
    local pill = { w = sb.BG_HEIGHT, h = sb.BG_HEIGHT, radius = sb.BG_HEIGHT / 2, fill = sb.BRACKET,
        popout = true, cursor = "pointer", hover = sb.BRACKET_HOVER, hoverAnimate = 0.15, pressScale = 0.94,
        align = "center",
        sb.symbol(symbol, { size = props.size or 15, color = color, animate = 0.2 }) }
    props.size = nil
    for k, v in props do
        pill[k] = v
    end
    return ui.stack(pill)
end

---------------------------------------------------------------------------
-- VOLUME
---------------------------------------------------------------------------

local TRANSPORT = {
    builtin = "laptopcomputer", usb = "cable.connector", bluetooth = "headphones", hdmi = "display",
    displayport = "display", airplay = "airplayaudio", thunderbolt = "bolt.horizontal",
}

-- one selectable audio device row (output or input)
local function deviceRow(w: number, name: string, symbol: string, active: boolean, accent: string, onClick)
    return ui.row{ w = w, gap = 8, pad = 4, radius = 8, cursor = "pointer",
        hover = HOVER, hoverAnimate = 0.15, onClick = onClick,
        ui.stack{ w = 24, h = 24, radius = 12, fill = if active then accent .. "33" else "#FFFFFF0D",
            sb.symbol(symbol, { size = 12, color = if active then accent else MUTED }) },
        sb.text{ text = name, size = 12, maxWidth = w - 64, color = if active then c.fg else "#D5C4A1" },
        ui.box{ grow = 1, h = 1 },
        sb.symbol("checkmark", { size = 11, color = c.green, opacity = if active then 1 else 0 }) }
end

local MIC_TRANSPORT = { builtin = "laptopcomputer", bluetooth = "headphones", other = "mic.fill" }

local function urlEncode(text: string): string
    return (string.gsub(text, "[^%w%-%._~]", function(ch) return string.format("%%%02X", string.byte(ch)) end))
end

-- vars.mic_inputs: "uid\tname\ttransport" lines
function P.micInputs(ctx)
    local raw = ctx.data.vars and ctx.data.vars.mic_inputs
    local list = {}
    if type(raw) ~= "string" then
        return list
    end
    for line in string.gmatch(raw, "[^\n]+") do
        local uid, name, transport = string.match(line, "^([^\t]+)\t([^\t]*)\t?([^\t]*)$")
        if uid then
            list[#list + 1] = { uid = uid, name = if name ~= "" then name else uid, transport = transport }
        end
    end
    return list
end

function P.volume(ctx)
    local W = P.W
    local IN = inner(W) - 20 -- inside a section
    local d = ctx.data
    local v = d.volume or 0
    local muted = d.muted == true
    local color = if muted then c.grey1 else c.blue

    local rows = {
        P.header(W, P.volumeSymbol(v, muted), c.blue, "Sound",
            P.iconButton(if muted then "speaker.slash.fill" else "speaker.wave.2.fill", "volume mute",
                if muted then c.red else c.blue, muted, if muted then "Unmute" else "Mute")),
        P.section(W, {
            P.caption("OUTPUT LEVEL"),
            P.sliderRow(IN, "sb-pop-volume", P.volumeSymbol(v, muted), color, v / 100, setVolume,
                "volume mute", "Mute"),
        }),
    }

    -- microphone
    local mic = d.microphone
    if mic and mic.volume then
        local mv = unit(mic.volume)
        local mmuted = mic.muted == true
        rows[#rows + 1] = P.section(W, {
            P.caption("MICROPHONE"),
            P.sliderRow(IN, "sb-pop-mic", if mmuted then "mic.slash.fill" else "mic.fill",
                if mmuted then c.grey1 else c.purple, mv,
                function(_, event)
                    if event.value then
                        omniwm.run(string.format("microphone set %d", math.round(event.value * 100)))
                    end
                end, "microphone mute", "Mute microphone"),
        })
    end

    -- output devices
    local outputs = d.outputs or {}
    if #outputs > 1 then
        local list = { P.caption("OUTPUT DEVICE") }
        for _, device in outputs do
            list[#list + 1] = deviceRow(IN, device.name, TRANSPORT[device.transport] or "hifispeaker.fill",
                device.default == true, c.blue, "volume output " .. device.id)
        end
        rows[#rows + 1] = P.section(W, list, { gap = 4 })
    end

    -- input devices (pushed by scripts/push-audio.sh; switched through SketchyHelper.app -> sketchy://mic/<uid>)
    local inputs = P.micInputs(ctx)
    if #inputs > 1 then
        local current = ctx.state.micPending or (d.vars and d.vars.mic_current)
        local list = { P.caption("INPUT DEVICE") }
        for _, device in inputs do
            local uid = device.uid
            list[#list + 1] = deviceRow(IN, device.name, MIC_TRANSPORT[device.transport] or "mic.fill",
                uid == current, c.purple, function(next)
                    next.state.micPending = uid
                    omniwm.open("sketchy://mic/" .. urlEncode(uid))
                    omniwm.after(3, function() next.state.micPending = nil end)
                end)
        end
        rows[#rows + 1] = P.section(W, list, { gap = 4 })
    end

    -- per-app mixer
    local apps = d.audioApps
    if apps and apps.access == "denied" then
        rows[#rows + 1] = P.button(inner(W), "Allow per-app volume", "lock.fill", "volume permission", c.yellow)
    elseif apps then
        local mixer = { P.caption("APPLICATIONS") }
        for _, app in apps.apps do
            if app.playing or app.muted or app.volume < 100 then
                local id = app.id
                local level = app.volume / 100
                mixer[#mixer + 1] = ui.row{ w = IN, gap = 8,
                    ui.icon{ app = id, w = 18, h = 18, opacity = if app.playing then 1 else 0.55 },
                    sb.text{ text = app.name, size = 11, w = 70, maxWidth = 70 },
                    ui.slider{ key = "sb-pop-app-" .. id, w = IN - 18 - 70 - 26 - 24, h = 12, value = level,
                        color = if app.muted then c.grey1 else c.aqua,
                        onChange = function(_, event)
                            if event.value then
                                omniwm.run(string.format("volume app %s set %d", id, math.round(event.value * 100)))
                            end
                        end },
                    P.iconButton(if app.muted then "speaker.slash.fill" else "speaker.wave.2.fill",
                        "volume app " .. id .. " mute", if app.muted then c.red else c.aqua, app.muted) }
            end
        end
        if #mixer > 1 then
            rows[#rows + 1] = P.section(W, mixer)
        end
    end

    return P.panel(W, rows)
end

---------------------------------------------------------------------------
-- WI-FI
---------------------------------------------------------------------------

function P.wifi(ctx)
    local W = P.W
    local IN = inner(W) - 20
    local d = ctx.data
    local wifi = P.wifiData(ctx)
    local symbol, color = P.wifiLook(wifi)

    local connected = P.wifiConnected(wifi)
    local status = if not wifi then "No data"
        elseif connected then "Connected"
        elseif wifi.power == false then "Off"
        else "Not connected"
    local rows = {
        P.header(W, symbol, color, "Wi-Fi",
            ui.row{ gap = 6, h = 20, pad = 0,
                ui.box{ w = 7, h = 7, radius = 3.5, fill = if connected then c.green else c.red },
                P.caption(string.upper(status)) }),
    }

    if wifi and connected then
        local name = wifi.ssid
        local level = rssiLevel(wifi.rssi)
        rows[#rows + 1] = P.section(W, {
            ui.row{ w = IN, gap = 10,
                ui.stack{ w = 36, h = 36, radius = 18, fill = c.aqua .. "26",
                    sb.symbol("wifi", { size = 16, color = c.aqua }) },
                ui.column{ gap = 2, center = false,
                    sb.text{ text = name or "Network name hidden", size = 14, maxWidth = IN - 90 },
                    P.caption(if wifi.rssi then rssiQuality(wifi.rssi) .. " signal" else "Signal unknown") },
                ui.box{ grow = 1, h = 1 },
                P.signalBars(level, c.aqua) },
        })
        local facts = {}
        if wifi.rssi then
            facts[#facts + 1] = P.kv(IN, "Signal", string.format("%d dBm", wifi.rssi), c.aqua)
        end
        if wifi.band then
            facts[#facts + 1] = P.kv(IN, "Band", wifi.band)
        end
        if wifi.channel then
            facts[#facts + 1] = P.kv(IN, "Channel", tostring(wifi.channel))
        end
        if wifi.security then
            facts[#facts + 1] = P.kv(IN, "Security", wifi.security, c.green)
        end
        if wifi.ip then
            facts[#facts + 1] = P.kv(IN, "IPv4", wifi.ip .. (if wifi.device then "  (" .. wifi.device .. ")" else ""))
        end
        if #facts > 0 then
            rows[#rows + 1] = P.section(W, facts, { gap = 5 })
        end
    end

    -- throughput graph from networkHistory
    local hist = d.networkHistory
    local net = d.network
    if hist and (#hist.down > 1 or #hist.up > 1) then
        local peak = 1
        for _, v in hist.down do
            peak = math.max(peak, v)
        end
        for _, v in hist.up do
            peak = math.max(peak, v)
        end
        local function scaled(list)
            local out = table.create(#list)
            for i, v in list do
                out[i] = v / peak * 100
            end
            return out
        end
        local gw = IN
        rows[#rows + 1] = P.section(W, {
            ui.row{ w = IN, gap = 6,
                sb.symbol("arrow.down", { size = 10, color = c.green }),
                sb.text{ text = if net then ctx.format.bytes(net.down, "file") .. "/s" else "—", size = 12,
                    reserve = "000.0 MB/s" },
                ui.box{ grow = 1, h = 1 },
                sb.symbol("arrow.up", { size = 10, color = c.orange }),
                sb.text{ text = if net then ctx.format.bytes(net.up, "file") .. "/s" else "—", size = 12,
                    reserve = "000.0 MB/s" } },
            ui.stack{ w = gw, h = 40,
                sb.graph(scaled(hist.down), gw, 40, c.green, "33"),
                sb.graph(scaled(hist.up), gw, 40, c.orange, "22") },
        })
    end

    if wifi and wifi.location ~= "authorized" and not wifi.ip then
        rows[#rows + 1] = P.button(inner(W), "Allow Location to show network name", "location.fill",
            "wifi authorize", c.yellow)
    end
    rows[#rows + 1] = P.button(inner(W), "Wi-Fi Settings", "gearshape.fill", "wifi settings")
    return P.panel(W, rows)
end

---------------------------------------------------------------------------
-- BATTERY
---------------------------------------------------------------------------

-- big sketchy battery: outlined body, coloured fill, percent inside, cap on the right
local function bigBattery(w: number, level: number, color: string, charging: boolean)
    local h = 34
    local body = w - 8
    local fillW = math.max(6, (body - 8) * level / 100)
    local label = { gap = 4,
        sb.text{ text = string.format("%d%%", level), size = 16, color = c.fg } }
    if charging then
        table.insert(label, 1, sb.symbol("bolt.fill", { size = 13, color = c.yellow }))
    end
    return ui.row{ gap = 2,
        ui.stack{ w = body, h = h, radius = 10, border = "#EBDBB266", borderWidth = 1.5,
            ui.box{ align = "leading", dx = 4, w = fillW, h = h - 8, radius = 7, fill = color .. "CC", animate = 0.3 },
            ui.row(label) },
        ui.box{ w = 4, h = 12, radius = 2, fill = "#EBDBB266" } }
end

function P.battery(ctx)
    local W = P.W
    local IN = inner(W) - 20
    local d = ctx.data
    if d.battery == nil then
        return P.panel(W, { P.header(W, "powerplug.fill", c.fg, "Power"), P.caption("No battery") })
    end
    local level = math.floor(d.battery + 0.5)
    local charging = d.charging == true
    local symbol, color = P.batteryLook(level, charging)
    local power = d.power or {}

    local trailing = nil
    if power.lowPower then
        trailing = ui.row{ h = 20, pad = 0, gap = 4, radius = 10, fill = c.yellow .. "33",
            sb.hspace(6), sb.symbol("tortoise.fill", { size = 10, color = c.yellow }),
            sb.text{ text = "LOW POWER", size = 10, color = c.yellow }, sb.hspace(6) }
    end

    local time = nil
    if not charging and power.remaining then
        time = duration(power.remaining) .. " remaining"
    elseif charging and power.full then
        time = duration(power.full) .. " until full"
    end

    local rows = {
        P.header(W, symbol, color, "Battery", trailing),
        P.section(W, {
            bigBattery(IN, level, color, charging),
            ui.row{ w = IN, gap = 6,
                sb.text{ text = batteryStatus(ctx), size = 12, color = color },
                ui.box{ grow = 1, h = 1 },
                P.caption(time or (if power.source == "ac" then "Power adapter" else "—"), { size = 12 }) },
        }, { gap = 10 }),
    }

    local facts = {}
    if power.health then
        local health = unit(power.health)
        facts[#facts + 1] = P.kv(IN, "Health", pct(health),
            if health >= 0.8 then c.green elseif health >= 0.6 then c.yellow else c.red)
    end
    if power.cycles then
        facts[#facts + 1] = P.kv(IN, "Cycle count", tostring(power.cycles))
    end
    if power.temperature then
        facts[#facts + 1] = P.kv(IN, "Temperature", string.format("%.1f°C", power.temperature),
            if power.temperature >= 40 then c.orange else c.fg)
    end
    if power.watts then
        facts[#facts + 1] = P.kv(IN, if charging then "Charging at" else "Drawing", string.format("%.1f W",
            math.abs(power.watts)), c.aqua)
    end
    if power.adapter then
        facts[#facts + 1] = P.kv(IN, "Adapter", string.format("%d W", math.floor(power.adapter + 0.5)))
    end
    if #facts > 0 then
        rows[#rows + 1] = P.section(W, facts, { gap = 5 })
    end
    rows[#rows + 1] = P.button(inner(W), "Battery Settings", "gearshape.fill", "battery settings")
    return P.panel(W, rows)
end

---------------------------------------------------------------------------
-- SYSTEM (sb-stats) — sketchy take on the default system-stats popout
---------------------------------------------------------------------------

local function uptime(seconds: number): string
    local t = math.floor(seconds)
    local d, h, m = t // 86400, (t % 86400) // 3600, (t % 3600) // 60
    if d > 0 then
        return string.format("up %dd %dh", d, h)
    elseif h > 0 then
        return string.format("up %dh %dm", h, m)
    end
    return string.format("up %dm", m)
end

local function frac(used: number, total: number): number?
    return if total > 0 then math.clamp(used / total, 0, 1) else nil
end

-- one metric: icon · TITLE · (graph) · temp · 42%  /  capsule meter  /  detail caption
local function metric(w: number, symbol: string, title: string, color: string, value: number?, detail: string?,
    temp: number?, hist: { number }?)
    local hot = (value ~= nil and value >= 0.9) or (temp ~= nil and temp > 90)
    local tint = if hot then c.orange else color
    local head = { w = w, gap = 8,
        sb.symbol(symbol, { size = 13, color = tint, w = 18 }),
        sb.text{ text = title, size = 13 },
        ui.box{ grow = 1, h = 1 } }
    if hist and #hist > 1 then
        head[#head + 1] = sb.graph(hist, 44, 14, tint, "33")
    end
    if temp then
        head[#head + 1] = P.caption(string.format("%d°C", math.floor(temp + 0.5)), { size = 11,
            color = if temp > 90 then c.red else MUTED })
    end
    head[#head + 1] = sb.text{ text = if value then pct(value) else "—", size = 13, reserve = "100%",
        color = if hot then c.orange else c.fg }
    local col = { w = w, gap = 5, center = false, ui.row(head), P.meter(w, 5, value or 0, tint) }
    if detail then
        col[#col + 1] = P.caption(detail, { maxWidth = w })
    end
    return ui.column(col)
end

function P.system(ctx)
    local W = P.W + 20
    local IN = inner(W) - 20
    local d = ctx.data
    local sys = d.system
    local thermal = d.thermal or {}
    local hist = (ctx.state.hist or {}) :: any -- rolling samples kept by sb-stats (shared state)

    local rows = {}
    if sys then
        rows[#rows + 1] = ui.row{ w = inner(W), gap = 10,
            ui.stack{ w = 34, h = 34, radius = 17, fill = c.green .. "26",
                sb.symbol("desktopcomputer", { size = 15, color = c.green }) },
            ui.column{ gap = 2, center = false, grow = 1,
                sb.text{ text = sys.host.name, size = 14, maxWidth = inner(W) - 130 },
                P.caption(sys.host.chip, { maxWidth = inner(W) - 130 }) },
            P.caption(uptime(sys.uptime), { size = 11 }) }
    else
        rows[#rows + 1] = P.header(W, "gauge.with.needle", c.green, "System")
    end

    -- usage meters
    local memV, memD = d.memory and d.memory / 100, nil
    local diskV, diskD = d.disk and d.disk / 100, nil
    if sys then
        memV = frac(sys.memory.used, sys.memory.total) or memV
        memD = ctx.format.bytes(sys.memory.used) .. " / " .. ctx.format.bytes(sys.memory.total)
        if sys.memory.pressure then
            memD ..= " · " .. sys.memory.pressure
        end
        diskV = frac(sys.disk.used, sys.disk.total) or diskV
        diskD = ctx.format.bytes(sys.disk.used, "file") .. " / " .. ctx.format.bytes(sys.disk.total, "file")
            .. " · " .. ctx.format.bytes(math.max(sys.disk.total - sys.disk.used, 0), "file") .. " free"
    end
    local meters = {
        metric(IN, "cpu", "CPU", c.green, d.cpu and d.cpu / 100, "Total processor", thermal.cpu,
            hist.cpu and hist.cpu.list),
    }
    if d.gpu then
        meters[#meters + 1] = metric(IN, "cube", "GPU", c.purple, d.gpu / 100, thermal.gpuName, thermal.gpu)
    end
    meters[#meters + 1] = metric(IN, "memorychip", "Memory", c.aqua, memV, memD, nil, hist.mem and hist.mem.list)
    if diskV then
        meters[#meters + 1] = metric(IN, "internaldrive", "Disk", c.yellow, diskV, diskD)
    end
    rows[#rows + 1] = P.section(W, meters, { gap = 12 })

    -- network
    local net = d.network
    local nh = d.networkHistory
    local netRows = { ui.row{ w = IN, gap = 8,
        sb.symbol("network", { size = 13, color = c.blue, w = 18 }),
        sb.text{ text = "Network", size = 13 } } }
    if nh and (#nh.down > 1 or #nh.up > 1) then
        local peak = 1024
        for _, v in nh.down do
            peak = math.max(peak, v)
        end
        for _, v in nh.up do
            peak = math.max(peak, v)
        end
        local function scaled(list)
            local out = table.create(#list)
            for i, v in list do
                out[i] = v / peak * 100
            end
            return out
        end
        netRows[#netRows + 1] = ui.stack{ w = IN, h = 40,
            sb.graph(scaled(nh.down), IN, 40, c.green, "33"),
            sb.graph(scaled(nh.up), IN, 40, c.orange, "22") }
    else
        netRows[#netRows + 1] = P.caption("Collecting data…")
    end
    netRows[#netRows + 1] = P.kv(IN, "↓ Download", if net then ctx.format.bytes(net.down, "file") .. "/s" else "—", c.green)
    netRows[#netRows + 1] = P.kv(IN, "↑ Upload", if net then ctx.format.bytes(net.up, "file") .. "/s" else "—", c.orange)
    if nh then
        netRows[#netRows + 1] = P.kv(IN, "Total", string.format("↓%s ↑%s", ctx.format.bytes(nh.received, "file"),
            ctx.format.bytes(nh.sent, "file")))
    end
    rows[#rows + 1] = P.section(W, netRows, { gap = 6 })

    -- machine details
    if sys then
        local facts = { P.kv(IN, "Model", sys.host.model), P.kv(IN, "macOS", sys.host.os) }
        for i, display in sys.displays do
            facts[#facts + 1] = P.kv(IN, if i == 1 then "Display" else "", string.format("%d×%d @ %dHz",
                display.w, display.h, display.hz))
        end
        rows[#rows + 1] = P.section(W, facts, { gap = 5 })
    end

    return P.panel(W, rows)
end

---------------------------------------------------------------------------
-- CALENDAR (clock in sb-right) — in-bar month view + agenda; Calendar.app only via the "Open Calendar" button
---------------------------------------------------------------------------

local CAL_PREV, CAL_NEXT, CAL_TODAY = "calendar month previous", "calendar month next", "calendar month today"
local AGENDA = 6

local function calScroll(ctx, event)
    local delta = if event.precise then event.dy / 12 else event.dy
    local total = ctx.state.monthScroll or 0
    if total * delta < 0 then
        total = 0
    end
    total += delta
    local steps = if total >= 0 then math.floor(total) else math.ceil(total)
    ctx.state.monthScroll = total - steps
    for _ = 1, math.abs(steps) do
        omniwm.run(if steps > 0 then CAL_PREV else CAL_NEXT)
    end
end

local function monthGrid(month, w: number)
    local cell = w / 7
    local marked = {}
    for _, day in month.marked do
        marked[day] = true
    end
    local rows = { gap = 2, center = false }
    local header = { gap = 0 }
    for i, symbol in month.weekdays do
        header[i] = ui.stack{ w = cell, h = 20, P.caption(string.upper(symbol), { size = 10 }) }
    end
    rows[1] = ui.row(header)
    local week = { gap = 0 }
    for _ = 1, month.offset do
        week[#week + 1] = ui.box{ w = cell, h = 32 }
    end
    for day = 1, month.days do
        local today = day == month.today
        week[#week + 1] = ui.column{ w = cell, h = 32, gap = 1, center = true,
            ui.stack{ w = 24, h = 24, radius = 12, fill = if today then c.green else nil,
                hover = if today then nil else HOVER,
                sb.text{ text = tostring(day), size = 12, color = if today then c.black0 else c.fg } },
            ui.box{ w = 4, h = 4, radius = 2, fill = if marked[day] and not today then c.aqua else nil } }
        if #week == 7 then
            rows[#rows + 1] = ui.row(week)
            week = { gap = 0 }
        end
    end
    if #week > 0 then
        rows[#rows + 1] = ui.row(week)
    end
    return ui.column(rows)
end

function P.calendar(ctx)
    local W = P.W + 20
    local IN = inner(W) - 20
    local data = ctx.data.calendar
    local now = ctx.data.seconds or os.time()
    local rows = {}

    local month = data and data.month
    if month then
        rows[#rows + 1] = P.header(W, "calendar", c.green, month.title,
            ui.row{ gap = 4,
                P.iconButton("chevron.left", CAL_PREV, c.fg, false, "Previous month"),
                P.iconButton("circle.fill", CAL_TODAY, c.green, false, "Today"),
                P.iconButton("chevron.right", CAL_NEXT, c.fg, false, "Next month") })
        rows[#rows + 1] = P.section(W, { monthGrid(month, IN) }, { onScroll = calScroll, gap = 0 })
    else
        rows[#rows + 1] = P.header(W, "calendar", c.green, os.date("%B %Y", now))
    end

    if not data then
        rows[#rows + 1] = P.caption("Loading…")
    elseif data.access == "full" then
        local agenda = { P.caption("UPCOMING") }
        for _, event in data.events do
            if event["end"] > now then
                local minutes = math.ceil((event.start - now) / 60)
                local soon = if event.allDay then nil
                    elseif minutes <= 0 then "now"
                    elseif minutes < 60 then string.format("in %dm", minutes)
                    else nil
                local row = { w = IN, gap = 8,
                    ui.box{ w = 3, h = 30, radius = 1.5, fill = event.color },
                    ui.column{ gap = 2, center = false, grow = 1,
                        sb.text{ text = event.title, size = 12, maxWidth = IN - 70 },
                        P.caption(event.day .. " · " .. (if event.allDay then "All day" else event.time),
                            { maxWidth = IN - 70 }) } }
                if soon then
                    row[#row + 1] = ui.row{ h = 18, gap = 0, radius = 9, fill = c.green .. "2E",
                        sb.hspace(6), sb.text{ text = soon, size = 10, color = c.green }, sb.hspace(6) }
                end
                agenda[#agenda + 1] = ui.row(row)
                if #agenda > AGENDA then
                    break
                end
            end
        end
        if #agenda == 1 then
            agenda[#agenda + 1] = P.caption("No upcoming events", { size = 12 })
        end
        rows[#rows + 1] = P.section(W, agenda, { gap = 8 })
    elseif data.access == "notDetermined" then
        rows[#rows + 1] = P.button(inner(W), "Allow Calendar Access", "calendar.badge.plus", "calendar authorize",
            c.yellow)
    else
        rows[#rows + 1] = P.button(inner(W), "Calendar Privacy Settings", "lock.fill", "calendar settings", c.yellow)
    end
    rows[#rows + 1] = P.button(inner(W), "Open Calendar", "arrow.up.forward.app", "calendar open")

    return P.panel(W, rows)
end

---------------------------------------------------------------------------
-- CONTROL CENTER
---------------------------------------------------------------------------

local function tile(w: number, symbol: string, color: string, on: boolean, title: string, sub: string, onClick,
    help: string?)
    return ui.column{ w = w, pad = 10, gap = 6, center = false, radius = 12, cursor = "pointer", help = help,
        fill = if on then color .. "1F" else SECTION_FILL,
        border = if on then color .. "55" else SECTION_BORDER, borderWidth = 1,
        hover = if on then color .. "38" else "#78787855", hoverAnimate = 0.15, pressScale = 0.97, onClick = onClick,
        ui.stack{ w = 28, h = 28, radius = 14, fill = if on then color else "#FFFFFF14",
            sb.symbol(symbol, { size = 13, color = if on then c.black0 else MUTED }) },
        sb.text{ text = title, size = 13 },
        P.caption(sub, { maxWidth = w - 20 }) }
end

local function bluetoothSummary(bt): (boolean, string)
    if not bt then
        return false, "Unavailable"
    elseif bt.access ~= "granted" then
        return false, "Allow access"
    elseif not bt.power then
        return false, "Off"
    end
    local n = 0
    for _, device in bt.devices do
        if device.connected then
            n += 1
        end
    end
    return true, if n > 0 then string.format("%d connected", n) else "On"
end

local function nowPlaying(ctx, w: number)
    local m = ctx.data.media
    if not m then
        return P.section(P.CC_W, {
            ui.row{ w = w, gap = 8,
                sb.icon(0xF144, { size = 18, color = c.grey1 }),
                P.caption("Nothing playing", { size = 12 }) } })
    end
    local art = if m.artwork
        then ui.image{ image = m.artwork, w = 42, h = 42, radius = 8 }
        else ui.stack{ w = 42, h = 42, radius = 8, fill = c.aqua .. "26",
            sb.icon(0xF1BC, { size = 20, color = c.aqua }) }
    local progress = nil
    if m.duration and m.duration > 0 and m.elapsed then
        local elapsed = m.elapsed
        if m.playing and m.sampledAt then
            elapsed += ((ctx.data.seconds or m.sampledAt) - m.sampledAt) * (m.rate or 1)
        end
        progress = P.meter(w, 4, elapsed / m.duration, c.aqua)
    end
    local rows = {
        ui.row{ w = w, gap = 10,
            ui.stack{ cursor = "pointer", onClick = "media open", art },
            ui.column{ gap = 2, center = false, grow = 1,
                sb.text{ text = m.title, size = 13, maxWidth = w - 42 - 10 - 96 },
                P.caption(m.artist, { maxWidth = w - 42 - 10 - 96 }) },
            ui.row{ gap = 4,
                P.iconButton("backward.fill", "media previous", c.fg),
                P.iconButton(if m.playing then "pause.fill" else "play.fill", "media toggle", c.aqua, true),
                P.iconButton("forward.fill", "media next", c.fg) } },
    }
    if progress then
        rows[#rows + 1] = progress
    end
    return P.section(P.CC_W, rows)
end

function P.control(ctx)
    local W = P.CC_W
    local IN = inner(W)
    local SIN = IN - 20
    local d = ctx.data
    local half = (IN - 10) / 2

    local wifi = P.wifiData(ctx)
    local wsym, wcolor = P.wifiLook(wifi)
    local won = P.wifiConnected(wifi)
    local wsub = if not wifi then "No data"
        elseif won then (wifi.ssid or "Connected")
        elseif wifi.power == false then "Off"
        else "Not connected"
    local bt = d.bluetooth
    local bon, bsub = bluetoothSummary(bt)

    local awake = d.awake
    local awakeOn = awake ~= nil and awake.on

    local user = d.user
    local rows = {
        P.header(W, "switch.2", c.green, "Control Center",
            if user then P.caption(user.name, { size = 12 }) else nil),
        ui.row{ w = IN, gap = 10,
            tile(half, wsym, c.aqua, won, "Wi-Fi", wsub,
                function(ctx2)
                    ctx2.state.part = "wifi"
                end, "Show Wi-Fi details"),
            tile(half, "dot.radiowaves.left.and.right", c.blue, bon, "Bluetooth", bsub,
                if bt and bt.access ~= "granted" then "bluetooth authorize" else "bluetooth settings") },
    }

    -- sliders
    local v = d.volume or 0
    local muted = d.muted == true
    local sliders = { P.caption("SOUND"),
        P.sliderRow(SIN, "sb-cc-volume", P.volumeSymbol(v, muted), if muted then c.grey1 else c.blue, v / 100,
            setVolume, function(ctx2)
                ctx2.state.part = "volume"
            end, "Sound details") }
    local br = d.brightness
    if br and br.available then
        sliders[#sliders + 1] = P.caption("DISPLAY")
        sliders[#sliders + 1] = P.sliderRow(SIN, "sb-cc-brightness", "sun.max.fill", c.yellow, unit(br.value),
            function(_, event)
                if event.value then
                    omniwm.run(string.format("brightness set %d", math.round(event.value * 100)))
                end
            end)
    end
    rows[#rows + 1] = P.section(W, sliders)

    rows[#rows + 1] = nowPlaying(ctx, SIN)

    -- awake + battery row
    local bottom = { w = IN, gap = 10,
        tile(half, "cup.and.saucer.fill", c.orange, awakeOn, "Keep Awake",
            if awakeOn then (if awake and awake["until"] then "Until " .. os.date("%H:%M", awake["until"]) else "On")
                else "Off",
            "awake toggle", "Toggle keep awake") }
    if d.battery ~= nil then
        local level = math.floor(d.battery + 0.5)
        local bsym, bcolor = P.batteryLook(level, d.charging == true)
        bottom[#bottom + 1] = tile(half, bsym, bcolor, true, string.format("%d%%", level), batteryStatus(ctx),
            function(ctx2)
                ctx2.state.part = "battery"
            end, "Battery details")
    end
    rows[#rows + 1] = ui.row(bottom)

    return P.panel(W, rows)
end

return P
