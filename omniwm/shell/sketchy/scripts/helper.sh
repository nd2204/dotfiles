#!/bin/sh
# Called by SketchyHelper.app with a sketchy:// URL.
PATH=/etc/profiles/per-user/${USER:-$(id -un)}/bin:/run/current-system/sw/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin
url=$1
case "$url" in
sketchy://mic/*)
    uid=$(printf '%s' "${url#sketchy://mic/}" | python3 -c 'import sys,urllib.parse;print(urllib.parse.unquote(sys.stdin.read()))')
    SwitchAudioSource -t input -u "$uid" >/dev/null 2>&1
    ;;
esac
exec /bin/sh "$(dirname "$0")/push-audio.sh"
