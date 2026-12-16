#!/bin/sh
# Sketchy: push network facts into the bar as ctx.data.vars.*
#   ipv4, ipv4_if                 current LAN IPv4 and the interface carrying it
#   wifi_if                       the Wi-Fi hardware device (e.g. en0)
#   wifi_rssi, wifi_channel,      Wi-Fi details from system_profiler — macOS 26 hides
#   wifi_band, wifi_security      association info from CoreWLAN, so OmniWM's own
#                                 ctx.data.wifi may say "not connected" (see lib/panels.luau)
# Run by the LaunchAgent sketchy-push-ip in nix/home/omniwm.nix (on network change + every 60s).

CTL=/opt/homebrew/bin/omniwmctl
[ -x "$CTL" ] || CTL=$(command -v omniwmctl) || exit 0

set_var() { # key value  (empty value -> unset)
    if [ -n "$2" ]; then "$CTL" shell set "$1" "$2" >/dev/null 2>&1
    else "$CTL" shell unset "$1" >/dev/null 2>&1; fi
}

# --- IPv4: default-route interface first, then the usual ports
IFACE=$(/sbin/route -n get default 2>/dev/null | /usr/bin/awk '/interface:/{print $2}')
IP=""
for i in $IFACE en0 en1 en2 en3; do
    IP=$(/usr/sbin/ipconfig getifaddr "$i" 2>/dev/null)
    if [ -n "$IP" ]; then IFACE=$i; break; fi
done
[ -n "$IP" ] || IFACE=""
set_var ipv4 "$IP"
set_var ipv4_if "$IFACE"

# --- Wi-Fi device
WIFI_IF=$(/usr/sbin/networksetup -listallhardwareports 2>/dev/null \
    | /usr/bin/awk '/Hardware Port: (Wi-Fi|AirPort)/{getline; print $2; exit}')
set_var wifi_if "$WIFI_IF"

# --- Wi-Fi details (only when the IPv4 actually goes over Wi-Fi)
RSSI="" CHANNEL="" BAND="" SECURITY=""
if [ -n "$WIFI_IF" ] && [ "$IFACE" = "$WIFI_IF" ]; then
    INFO=$(/usr/sbin/system_profiler SPAirPortDataType 2>/dev/null \
        | /usr/bin/awk '/Current Network Information:/{f=1; next} f&&/Other Local Wi-Fi Networks:/{exit} f')
    RSSI=$(printf '%s\n' "$INFO" | /usr/bin/sed -n 's/.*Signal \/ Noise: *\(-\{0,1\}[0-9]\{1,\}\) dBm.*/\1/p' | /usr/bin/head -1)
    CHAN_LINE=$(printf '%s\n' "$INFO" | /usr/bin/awk -F': ' '/Channel:/{print $2; exit}')
    CHANNEL=$(printf '%s' "$CHAN_LINE" | /usr/bin/awk '{print $1}')
    BAND=$(printf '%s' "$CHAN_LINE" | /usr/bin/sed -n 's/.*(\([0-9.]*GHz\).*/\1/p')
    SECURITY=$(printf '%s\n' "$INFO" | /usr/bin/awk -F': ' '/Security:/{print $2; exit}')
fi
set_var wifi_rssi "$RSSI"
set_var wifi_channel "$CHANNEL"
set_var wifi_band "$BAND"
set_var wifi_security "$SECURITY"
# audio input devices for the volume panel
/bin/sh "$(dirname "$0")/push-audio.sh"
exit 0
