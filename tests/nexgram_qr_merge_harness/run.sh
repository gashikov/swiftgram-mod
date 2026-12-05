#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
SWIFTC="${SWIFTC:-swiftc}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
"$SWIFTC" tests/nexgram_qr_merge_harness/main.swift submodules/TelegramUI/Components/QrStudioScreen/Sources/QrStudioGiftMerge.swift -o "$tmp/test"
"$tmp/test"
