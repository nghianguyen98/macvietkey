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
(cd "$OUT" && clang++ -std=c++17 -fobjc-arc -g -Wno-deprecated-declarations -Wno-incomplete-implementation \
    -I"$ENGINE" -I"$APPSRC" "$ENGINE"/*.cpp "$APPSRC/MKVToolsBridge.mm" "$ROOT/Tests/ToolsBridgeTests.mm" \
    -framework Cocoa -framework Carbon -o mkv_tools_tests)
"$OUT/mkv_tools_tests"
clang -fobjc-arc -g -Wno-deprecated-declarations -I"$APPSRC" "$APPSRC/OpenKeyManager.m" "$ROOT/Tests/PermissionTests.m" \
    -framework Cocoa -framework ApplicationServices -o "$OUT/mkv_permission_tests"
CFFIXED_USER_HOME="$OUT/home" sh -c 'mkdir -p "$CFFIXED_USER_HOME/Library/Logs" && "$0"' "$OUT/mkv_permission_tests"
clang -fobjc-arc -g -I"$APPSRC" "$ROOT/Tests/EditorPolicyTests.m" -framework Foundation -o "$OUT/mkv_editor_tests"
"$OUT/mkv_editor_tests"
