#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
SWIFTC="${SWIFTC:-swiftc}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
mkdir -p "$HOME"
for module in SGAppGroupIdentifier SGLogging UIKit TelegramCore; do
    "$SWIFTC" -emit-module -emit-library -module-name "$module" "tests/nexgram_appearance_harness/$module.swift" -o "$tmp/lib$module.so" -emit-module-path "$tmp/$module.swiftmodule"
done
"$SWIFTC" -emit-module -emit-library -module-name SGSimpleSettings -I "$tmp" -L "$tmp" -lSGAppGroupIdentifier -lSGLogging Swiftgram/SGSimpleSettings/Sources/*.swift -o "$tmp/libSGSimpleSettings.so" -emit-module-path "$tmp/SGSimpleSettings.swiftmodule"
"$SWIFTC" -I "$tmp" -L "$tmp" -lSGSimpleSettings -lTelegramCore -lUIKit -lSGAppGroupIdentifier -lSGLogging tests/nexgram_appearance_harness/main.swift submodules/AccountContext/Sources/PeerNameColors.swift -o "$tmp/test"
export LD_LIBRARY_PATH="$tmp${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$tmp/test" write
"$tmp/test" read
