#!/bin/bash
# Runs the unit tests. Uses Xcode when it is installed, otherwise the Command Line Tools.
# The tests use simulated input only: they never create an event tap or cover a display.
set -euo pipefail
cd "$(dirname "$0")/.."

if xcodebuild -version >/dev/null 2>&1; then
    exec xcodebuild test -project CleanSlate.xcodeproj -scheme CleanSlate \
        -destination "platform=macOS" -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO
fi

echo "Xcode not found; testing with the Command Line Tools."
developer="$(xcode-select -p)"
frameworks="$developer/Library/Developer/Frameworks"
libraries="$developer/Library/Developer/usr/lib"
runner="build/tests"
mkdir -p "$runner"

cat > "$runner/Runner.swift" <<'SWIFT'
import Testing
@main struct Runner { static func main() async { await Testing.__swiftPMEntryPoint() as Never } }
SWIFT

sources=()
while IFS= read -r file; do sources+=("$file"); done \
    < <(find CleanSlate CleanSlateTests -name '*.swift' ! -name main.swift | sort)

swiftc -swift-version 5 -Onone -Xfrontend -disable-cross-import-overlays -module-name CleanSlateTests -target "$(uname -m)-apple-macosx14.0" \
    -F "$frameworks" -plugin-path "$developer/usr/lib/swift/host/plugins/testing" \
    -Xlinker -rpath -Xlinker "$frameworks" -Xlinker -rpath -Xlinker "$libraries" \
    "${sources[@]}" "$runner/Runner.swift" -o "$runner/CleanSlateTests"
# With a variable named S in the environment, this Testing library finds no tests (and exits 69).
env -u S "$runner/CleanSlateTests" --testing-library swift-testing "$@"
