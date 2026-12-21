#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

mode=${1:-}
if [[ $# -gt 1 || ( -n "$mode" && "$mode" != --notarize ) ]]; then
    printf '%s\n' 'Usage: bash build.sh [--notarize]' >&2
    exit 2
fi
if [[ "$mode" == --notarize ]]; then
    : "${QUIETBADGE_SIGNING_IDENTITY:?Set a Developer ID Application identity}"
    : "${QUIETBADGE_NOTARY_PROFILE:?Set a notarytool Keychain profile}"
fi

mkdir -p .build
stage=$(mktemp -d .build/bundle.XXXXXXXX)
app="$stage/QuietBadge.app"
agents="$app/Contents/Library/LaunchAgents"
iconset="$stage/QuietBadge.iconset"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$agents" "$iconset"
cp Info.plist "$app/Contents/Info.plist"
cp Resources/local.menu-bar-visibility.login.plist "$agents/"
for size in 16 32 128 256 512; do
    /usr/bin/sips -z "$size" "$size" Resources/QuietBadge.png --out "$iconset/icon_${size}x${size}.png" >/dev/null
    /usr/bin/sips -z "$((size * 2))" "$((size * 2))" Resources/QuietBadge.png --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
/usr/bin/iconutil -c icns "$iconset" -o "$app/Contents/Resources/QuietBadge.icns"
/usr/bin/plutil -lint "$app/Contents/Info.plist" "$agents/local.menu-bar-visibility.login.plist"
xcrun swiftc -O -warnings-as-errors -target arm64-apple-macosx27.3 \
    Sources/Visibility.swift Sources/main.swift Sources/App.swift -o "$app/Contents/MacOS/QuietBadge"

if [[ -n "${QUIETBADGE_SIGNING_IDENTITY:-}" ]]; then
    /usr/bin/codesign --options runtime --timestamp --sign "$QUIETBADGE_SIGNING_IDENTITY" "$app"
else
    /usr/bin/codesign --sign - "$app"
fi
/usr/bin/codesign --verify --deep --strict "$app"

if [[ "$mode" == --notarize ]]; then
    /usr/bin/ditto -c -k --keepParent "$app" "$stage/notary-submission.zip"
    xcrun notarytool submit "$stage/notary-submission.zip" --keychain-profile "$QUIETBADGE_NOTARY_PROFILE" --wait
    xcrun stapler staple "$app"
    xcrun stapler validate "$app"
    /usr/sbin/spctl --assess --type execute --verbose "$app"

    image="$stage/QuietBadge.dmg"
    contents="$stage/dmg-contents"
    mkdir "$contents"
    /usr/bin/ditto "$app" "$contents/QuietBadge.app"
    ln -s /Applications "$contents/Applications"
    /usr/bin/hdiutil create -quiet -volname QuietBadge -srcfolder "$contents" -format UDZO "$image"
    /usr/bin/codesign --timestamp --sign "$QUIETBADGE_SIGNING_IDENTITY" "$image"
    xcrun notarytool submit "$image" --keychain-profile "$QUIETBADGE_NOTARY_PROFILE" --wait
    xcrun stapler staple "$image"
    xcrun stapler validate "$image"
    /usr/bin/codesign --verify --strict "$image"
    /usr/sbin/spctl --assess --type open --context context:primary-signature --verbose "$image"
    printf 'Disk image: %s\n' "$image"
fi
/usr/bin/ditto -c -k --keepParent "$app" "$stage/QuietBadge.zip"
printf 'Archive: %s\n' "$stage/QuietBadge.zip"
