#!/bin/sh
# Bien dich va chay test engine: sh Tests/run.sh
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
ENGINE="$ROOT/Sources/OpenKey/engine"
clang++ -std=c++17 -g -Wno-deprecated-declarations -fsanitize=address,undefined \
    -I"$ENGINE" "$ENGINE"/*.cpp "$ROOT/Tests/EngineTests.cpp" -o "$OUT/engine_tests"
"$OUT/engine_tests"
clang -std=c11 -g -fsanitize=address,undefined -I"$ROOT/Sources/OpenKey/macOS/ModernKey" \
    "$ROOT/Tests/SecureInputTests.c" -o "$OUT/secure_tests"
"$OUT/secure_tests"
APPSRC="$ROOT/Sources/OpenKey/macOS/ModernKey"
clang -fobjc-arc -g -Wno-incomplete-implementation -I"$APPSRC" "$APPSRC/MKVSettingsBridge.m" "$ROOT/Tests/SettingsBridgeStubs.m" \
    "$ROOT/Tests/SettingsBridgeTests.m" -framework Cocoa -framework ApplicationServices -framework Carbon \
    -o "$OUT/mkv_bridge_tests"
"$OUT/mkv_bridge_tests"
