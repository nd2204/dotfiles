#!/bin/sh
# Push audio input devices to OmniWM shell vars (read by lib/panels.luau, volume panel):
#   mic_inputs  = "uid<TAB>name<TAB>transport" lines, one per input device
#   mic_current = uid of the default input device
PATH=/etc/profiles/per-user/${USER:-$(id -un)}/bin:/run/current-system/sw/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin
command -v SwitchAudioSource >/dev/null || exit 0
command -v omniwmctl >/dev/null || exit 0
list=$(SwitchAudioSource -a -t input -f json | python3 -c '
import sys, json
for line in sys.stdin:
    line = line.strip()
    if not line: continue
    d = json.loads(line)
    uid = d.get("uid", "")
    t = "bluetooth" if ":input" in uid or uid.count("-") >= 5 else ("builtin" if uid.startswith("BuiltIn") else "other")
    print("\t".join([uid, d.get("name", ""), t]))
')
cur=$(SwitchAudioSource -c -t input -f json | python3 -c 'import sys,json; print(json.loads(sys.stdin.read()).get("uid",""))')
omniwmctl shell set mic_inputs "$list" >/dev/null 2>&1
omniwmctl shell set mic_current "$cur" >/dev/null 2>&1
