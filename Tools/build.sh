#!/bin/sh
# Build Release, ky ad-hoc ("Sign to Run Locally").
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT/Sources/OpenKey/macOS"
xcodebuild -project OpenKey.xcodeproj -scheme OpenKey -configuration Release -derivedDataPath build -quiet \
    CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO "OTHER_CFLAGS=-ffile-prefix-map=$ROOT=." clean build
APP="$PWD/build/Build/Products/Release/MacKeyViet.app"
# Bo ky hieu go loi (chua duong dan tren may build), roi ky ad-hoc lai
strip -S "$APP/Contents/MacOS/MacKeyViet"
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"
echo "BUILD XONG: $APP"
