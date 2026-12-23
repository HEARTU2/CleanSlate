#!/bin/bash
# Builds a universal, Release build of CleanSlate.app into build/.
# Uses Xcode when it is installed, otherwise the Command Line Tools.
#
#   SIGN_IDENTITY   Code-signing identity. Defaults to "-", an ad hoc signature.
set -euo pipefail
cd "$(dirname "$0")/.."

identity="${SIGN_IDENTITY:--}"
app="build/CleanSlate.app"

# The Xcode project is the only place versions and identifiers are written down.
setting() { sed -n "s/^[[:space:]]*$1 = \(.*\);/\1/p" CleanSlate.xcodeproj/project.pbxproj | tr -d '"' | grep -v Tests | head -1; }

rm -rf "$app"
mkdir -p build

if xcodebuild -version >/dev/null 2>&1; then
    xcodebuild -project CleanSlate.xcodeproj -scheme CleanSlate -configuration Release \
        -destination "generic/platform=macOS" -derivedDataPath build/DerivedData \
        ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO build
    ditto build/DerivedData/Build/Products/Release/CleanSlate.app "$app"
else
    echo "Xcode not found; building with the Command Line Tools."
    target="$(setting MACOSX_DEPLOYMENT_TARGET)"
    work="build/work"
    rm -rf "$work"
    mkdir -p "$work" "$app/Contents/MacOS" "$app/Contents/Resources"

    sources=()
    jobs=()
    while IFS= read -r file; do sources+=("$file"); done < <(find CleanSlate -name '*.swift' | sort)
    for arch in arm64 x86_64; do
        swiftc -swift-version 5 -Osize -whole-module-optimization -module-name CleanSlate \
            -target "$arch-apple-macosx$target" -Xlinker -dead_strip "${sources[@]}" -o "$work/$arch" &
        jobs+=($!)
    done
    for job in "${jobs[@]}"; do wait "$job"; done
    lipo -create "$work/arm64" "$work/x86_64" -output "$app/Contents/MacOS/CleanSlate"

    sed -e "s/\$(EXECUTABLE_NAME)/CleanSlate/" -e "s/\$(PRODUCT_NAME)/CleanSlate/" \
        -e "s/\$(PRODUCT_BUNDLE_IDENTIFIER)/$(setting PRODUCT_BUNDLE_IDENTIFIER)/" \
        -e "s/\$(MARKETING_VERSION)/$(setting MARKETING_VERSION)/" \
        -e "s/\$(CURRENT_PROJECT_VERSION)/$(setting CURRENT_PROJECT_VERSION)/" \
        -e "s/\$(MACOSX_DEPLOYMENT_TARGET)/$target/" \
        CleanSlate/Resources/Info.plist > "$app/Contents/Info.plist"
    plutil -lint -s "$app/Contents/Info.plist"
    printf 'APPL????' > "$app/Contents/PkgInfo"
    find CleanSlate/Resources -type f \( -name '*.rtf' -o -name '*.icns' -o -name '*.car' \) \
        -exec cp {} "$app/Contents/Resources/" \;
fi

[[ -f "$app/Contents/Resources/AppIconClassic.icns" ]] || { echo "The app has no classic icon." >&2; exit 1; }
[[ -f "$app/Contents/Resources/Assets.car" ]] ||
    echo "Note: no macOS 26 icon yet. See docs/ICON.md."

# Local and debug symbols are not needed to run, and name the folder the app was built in.
strip -Sx "$app/Contents/MacOS/CleanSlate"

options=(--force --options runtime --sign "$identity")
[[ "$identity" == "-" ]] || options+=(--timestamp)
codesign "${options[@]}" "$app"
codesign --verify --strict "$app"
echo "Built $app ($(lipo -archs "$app/Contents/MacOS/CleanSlate"))"
