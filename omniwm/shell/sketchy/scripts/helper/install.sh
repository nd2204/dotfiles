#!/bin/sh
# Build ~/Applications/SketchyHelper.app: a background AppleScript applet that handles
# sketchy:// URLs opened by OmniWM widgets (omniwm.open). Used by the volume panel to
# switch the default audio input: sketchy://mic/<uid> -> scripts/helper.sh -> SwitchAudioSource.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
APP="$HOME/Applications/SketchyHelper.app"
P="$APP/Contents/Info.plist"
mkdir -p "$HOME/Applications"
rm -rf "$APP"
osacompile -o "$APP" "$HERE/SketchyHelper.applescript"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier local.sketchy.helper" "$P" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string local.sketchy.helper" "$P"
/usr/libexec/PlistBuddy -c "Add :LSUIElement bool true" "$P"
/usr/libexec/PlistBuddy \
    -c "Add :CFBundleURLTypes array" \
    -c "Add :CFBundleURLTypes:0 dict" \
    -c "Add :CFBundleURLTypes:0:CFBundleURLName string local.sketchy.helper" \
    -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" \
    -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string sketchy" "$P"
codesign --force -s - "$APP"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP"
echo "installed $APP"
