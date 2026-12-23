#!/bin/bash
# Builds CleanSlate and packs dist/CleanSlate-<version>.dmg, .zip and .sha256.
#
#   --no-layout      Skip the Finder window layout, for machines with no logged-in desktop.
#
#   SIGN_IDENTITY    "Developer ID Application: …". Without it, the app is ad hoc signed.
#   NOTARY_PROFILE   A `notarytool store-credentials` profile. Needs SIGN_IDENTITY.
set -euo pipefail
cd "$(dirname "$0")/.."

layout=true
case "${1:-}" in
    "") ;;
    --no-layout) layout=false ;;
    *) echo "usage: $0 [--no-layout]" >&2; exit 64 ;;
esac
fail() { echo "$*" >&2; exit 1; }

identity="${SIGN_IDENTITY:-}"
notary="${NOTARY_PROFILE:-}"
[[ -z "$notary" || -n "$identity" ]] || fail "NOTARY_PROFILE needs SIGN_IDENTITY."
volume="CleanSlate"
[[ ! -e "/Volumes/$volume" ]] || fail "A volume named $volume is already mounted. Eject it first."

./scripts/build.sh
app="build/CleanSlate.app"
version="$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Unexpected version: $version"
# The app must not carry the name of the account that built it.
if strings -a "$app/Contents/MacOS/CleanSlate" | grep -E "/Users/[A-Za-z0-9._-]+/" >/dev/null; then
    fail "The executable records a home folder path. Refusing to package it."
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/cleanslate.XXXXXXXX")"
mounted=""
cleanup() {
    [[ -z "$mounted" ]] || hdiutil detach "$mounted" -force >/dev/null 2>&1 || true
    rm -rf "$work"
}
trap cleanup EXIT

notarize() { xcrun notarytool submit "$1" --keychain-profile "$notary" --wait; }
if [[ -n "$notary" ]]; then
    ditto -c -k --keepParent "$app" "$work/notarize.zip"
    notarize "$work/notarize.zip"
    xcrun stapler staple "$app"
fi

mkdir -p dist
base="CleanSlate-$version"
rm -f "dist/$base.dmg" "dist/$base.zip" "dist/$base.sha256"
ditto -c -k --keepParent "$app" "dist/$base.zip"

# Disk image: the app, an Applications shortcut, and the first-open guide when it is needed.
stage="$work/stage"
guide="How to Open CleanSlate.rtf"
mkdir -p "$stage/.background"
ditto "$app" "$stage/CleanSlate.app"
ln -s /Applications "$stage/Applications"
if [[ -n "$notary" ]]; then
    height=358
    swift scripts/make-dmg-background.swift "$stage/.background/background.pdf" --notarized
else
    height=508
    swift scripts/make-dmg-background.swift "$stage/.background/background.pdf"
    textutil -convert rtf packaging/how-to-open.html -output "$stage/$guide"
fi

hdiutil create -quiet -volname "$volume" -srcfolder "$stage" -fs HFS+ -format UDRW -ov "$work/layout.dmg"
mounted="$(hdiutil attach -readwrite -noverify -noautoopen "$work/layout.dmg" | awk -F'\t' '/\/Volumes\//{print $NF}' | tail -1)"
[[ "$mounted" == "/Volumes/$volume" ]] || fail "Unexpected mount point: $mounted"

if $layout; then
    # The window's content is 680 points wide; its title bar adds 28 points to the height.
    osascript - "$height" "$([[ -n "$notary" ]] || echo "$guide")" <<'APPLESCRIPT'
on run {windowHeight, guideName}
    tell application "Finder"
        tell disk "CleanSlate"
            open
            delay 1
            set current view of container window to icon view
            set toolbar visible of container window to false
            set statusbar visible of container window to false
            set the bounds of container window to {160, 120, 840, 120 + (windowHeight as integer)}
            set options to the icon view options of container window
            set arrangement of options to not arranged
            set icon size of options to 112
            set text size of options to 12
            set background picture of options to file ".background:background.pdf"
            set position of item "CleanSlate.app" of container window to {170, 168}
            set position of item "Applications" of container window to {510, 168}
            if guideName is not "" then set position of item guideName of container window to {588, 395}
            delay 0.5
            close
            open
            update without registering applications
            delay 1.5
            close
        end tell
    end tell
end run
APPLESCRIPT
fi
chmod -Rf go-w "$mounted" || true
sync
hdiutil detach "$mounted" -quiet
mounted=""
hdiutil convert -quiet "$work/layout.dmg" -format UDZO -imagekey zlib-level=9 -o "dist/$base.dmg"
if [[ -n "$identity" ]]; then codesign --force --timestamp --sign "$identity" "dist/$base.dmg"; fi
if [[ -n "$notary" ]]; then
    notarize "dist/$base.dmg"
    xcrun stapler staple "dist/$base.dmg"
fi
(cd dist && shasum -a 256 "$base.dmg" "$base.zip" > "$base.sha256")

# Open both finished files the way a person would and check what is inside.
hdiutil verify -quiet "dist/$base.dmg"
check="$work/check"
mkdir -p "$check" "$work/unzipped"
hdiutil attach -readonly -noverify -nobrowse -noautoopen -mountpoint "$check" "dist/$base.dmg" >/dev/null
mounted="$check"
ditto -x -k "dist/$base.zip" "$work/unzipped"
[[ "$(readlink "$check/Applications")" == /Applications ]] || fail "The Applications shortcut is missing."
[[ -n "$notary" || -f "$check/$guide" ]] || fail "The guide is missing."
if $layout; then [[ -f "$check/.DS_Store" ]] || fail "The window layout is missing."; fi
for copy in "$check/CleanSlate.app" "$work/unzipped/CleanSlate.app"; do
    codesign --verify --strict "$copy"
    cmp "$app/Contents/MacOS/CleanSlate" "$copy/Contents/MacOS/CleanSlate"
done

echo
echo "Packaged:"
cat "dist/$base.sha256"
