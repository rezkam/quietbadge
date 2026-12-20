#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

label=local.menu-bar-visibility
app="$HOME/Applications/QuietBadge.app"
agent="$HOME/Library/LaunchAgents/$label.plist"
if [[ -e "$app" || -L "$app" || -e "$agent" || -L "$agent" ]]; then
    printf '%s\n' 'An installation already exists. Move the old app and LaunchAgent aside first.' >&2
    exit 1
fi

mkdir -p .build
stage=$(mktemp -d .build/install.XXXXXXXX)
bundle="$stage/QuietBadge.app"
plist="$stage/$label.plist"
mkdir -p "$bundle/Contents/MacOS"
cp Info.plist "$bundle/Contents/Info.plist"
xcrun swiftc -O -warnings-as-errors -target "$(uname -m)-apple-macosx27.3" \
    Sources/Visibility.swift Sources/main.swift -o "$bundle/Contents/MacOS/QuietBadge"

if [[ -n "${QUIETBADGE_SIGNING_IDENTITY:-}" ]]; then
    /usr/bin/codesign --options runtime --timestamp --sign "$QUIETBADGE_SIGNING_IDENTITY" "$bundle"
else
    /usr/bin/codesign --sign - "$bundle"
fi
/usr/bin/codesign --verify --strict "$bundle"

/usr/bin/plutil -create xml1 "$plist"
/usr/bin/plutil -insert Label -string "$label" "$plist"
/usr/bin/plutil -insert AssociatedBundleIdentifiers -array "$plist"
/usr/bin/plutil -insert AssociatedBundleIdentifiers.0 -string "$label" "$plist"
/usr/bin/plutil -insert LimitLoadToSessionType -string Aqua "$plist"
/usr/bin/plutil -insert RunAtLoad -bool true "$plist"
/usr/bin/plutil -insert ProgramArguments -array "$plist"
/usr/bin/plutil -insert ProgramArguments.0 -string "$app/Contents/MacOS/QuietBadge" "$plist"
/usr/bin/plutil -lint "$plist"

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
mv -n "$bundle" "$app"
test ! -e "$bundle"
/usr/bin/codesign --verify --strict "$app"
(set -o noclobber; /bin/cat "$plist" > "$agent")
printf '%s\n' 'Installed QuietBadge. It will run at your next login.'
