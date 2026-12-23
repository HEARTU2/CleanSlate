#!/bin/bash
# Builds the app's two icons from design/AppIcon.icon into CleanSlate/Resources. The results are checked in, so
# building CleanSlate itself needs neither this script nor Xcode.
#
#   AppIconClassic.icns   macOS 13 to 15
#   Assets.car            macOS 26 and later. Needs Xcode 26.0.
#
#   --require-modern      Fail, rather than skip it, when the modern icon can't be compiled.
set -euo pipefail
cd "$(dirname "$0")/.."

resources="CleanSlate/Resources"
work="$(mktemp -d "${TMPDIR:-/tmp}/cleanslate-icon.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT

swift scripts/make-icon.swift design/AppIcon.icon "$work/AppIconClassic.iconset"

# iconutil compresses the pictures again, badly, which doubles the size. So it only makes the two smallest, and the
# rest are added here. An .icns file is a list of pictures, each after a four-letter type and its length.
pictures="$work/AppIconClassic.iconset"
if command -v oxipng >/dev/null; then oxipng -q -o max --strip safe "$pictures"/*.png; else echo "Install oxipng for a smaller icon."; fi
mkdir "$work/small.iconset"
cp "$pictures"/icon_{16x16,32x32}.png "$work/small.iconset"
iconutil -c icns "$work/small.iconset" -o "$work/small.icns"
length() { printf '%08x' "$1" | xxd -r -p; }
{
    tail -c +9 "$work/small.icns"
    # 256 and 512 points need no pictures of their own: the double-size ones for 128 and 256 are the same.
    for entry in ic11:16x16@2x ic12:32x32@2x ic07:128x128 ic13:128x128@2x ic14:256x256@2x ic10:512x512@2x; do
        picture="$pictures/icon_${entry#*:}.png"
        printf '%s' "${entry%%:*}"
        length $(($(stat -f %z "$picture") + 8))
        cat "$picture"
    done
} > "$work/entries"
{ printf 'icns'; length $(($(stat -f %z "$work/entries") + 8)); cat "$work/entries"; } > "$resources/AppIconClassic.icns"
echo "Wrote $resources/AppIconClassic.icns"

# Later versions of Xcode always add flat copies, which macOS 15 would show instead of the classic icon.
xcode="$(xcodebuild -version 2>/dev/null | sed -n 's/^Xcode //p' || true)"
if [[ "$xcode" != 26.0* ]]; then
    echo "Skipped $resources/Assets.car: this needs Xcode 26.0, not ${xcode:-the Command Line Tools}."
    [[ "${1:-}" != "--require-modern" ]] || exit 1
    exit 0
fi

# The last two options leave the flat copies out. actool warns that it couldn't make one, as intended.
xcrun actool design/AppIcon.icon --compile "$work" --app-icon AppIcon \
    --platform macosx --target-device mac --minimum-deployment-target 26.0 \
    --enable-on-demand-resources NO --development-region en \
    --output-partial-info-plist "$work/partial.plist" --output-format human-readable-text --warnings --errors \
    --enable-icon-stack-fallback-generation=disabled --include-all-app-icons
xcrun assetutil --info "$work/Assets.car" > "$work/info.json"
grep -q '"AssetType" : "IconImageStack"' "$work/info.json" || { echo "The compiled catalog has no layered icon." >&2; exit 1; }
if grep -q '"AssetType" : "Icon Image"' "$work/info.json"; then
    echo "The compiled catalog has a flat icon, which would replace the classic icon on macOS 15." >&2
    exit 1
fi
cp "$work/Assets.car" "$resources/Assets.car"
echo "Wrote $resources/Assets.car"
