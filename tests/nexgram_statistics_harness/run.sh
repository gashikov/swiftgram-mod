#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
SWIFTC="${SWIFTC:-swiftc}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
"$SWIFTC" -emit-module -emit-library -module-name SwiftSignalKit tests/nexgram_statistics_harness/SwiftSignalKit.swift -o "$tmp/libSwiftSignalKit.so" -emit-module-path "$tmp/SwiftSignalKit.swiftmodule"
"$SWIFTC" -emit-module -emit-library -module-name Postbox -I "$tmp" -L "$tmp" -lSwiftSignalKit tests/nexgram_statistics_harness/Postbox.swift -o "$tmp/libPostbox.so" -emit-module-path "$tmp/Postbox.swiftmodule"
"$SWIFTC" -I "$tmp" -L "$tmp" -lSwiftSignalKit -lPostbox tests/nexgram_statistics_harness/main.swift submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalStatistics.swift -o "$tmp/test"
TZ=UTC LD_LIBRARY_PATH="$tmp${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" "$tmp/test"
