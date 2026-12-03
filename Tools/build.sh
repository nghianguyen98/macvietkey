#!/bin/sh
# Build Release, ky ad-hoc ("Sign to Run Locally").
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT/Sources/OpenKey/macOS"
xcodebuild -project OpenKey.xcodeproj -scheme OpenKey -configuration Release -derivedDataPath build -quiet clean build
APP="$PWD/build/Build/Products/Release/MacKeyViet.app"
codesign --verify --deep --strict "$APP"
echo "BUILD XONG: $APP"
