#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
SWIFTC="${SWIFTC:-swiftc}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
"$SWIFTC" -emit-module -emit-library -module-name SwiftSignalKit tests/nexgram_storage_harness/SwiftSignalKit.swift -o "$tmp/libSwiftSignalKit.so" -emit-module-path "$tmp/SwiftSignalKit.swiftmodule"
"$SWIFTC" -emit-module -emit-library -module-name Postbox -I "$tmp" -L "$tmp" -lSwiftSignalKit tests/nexgram_storage_harness/Postbox.swift -o "$tmp/libPostbox.so" -emit-module-path "$tmp/Postbox.swiftmodule"
"$SWIFTC" -emit-module -emit-library -module-name SGSimpleSettings tests/nexgram_storage_harness/SGSimpleSettings.swift -o "$tmp/libSGSimpleSettings.so" -emit-module-path "$tmp/SGSimpleSettings.swiftmodule"
"$SWIFTC" -I "$tmp" -L "$tmp" -lSwiftSignalKit -lPostbox -lSGSimpleSettings tests/nexgram_storage_harness/main.swift submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalGifts.swift -o "$tmp/test"
LD_LIBRARY_PATH="$tmp${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" "$tmp/test"
