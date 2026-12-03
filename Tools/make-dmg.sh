#!/bin/sh
# Build Release roi dong goi thanh dist/MacKeyViet.dmg
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
sh "$ROOT/Tools/build.sh"
APP="$ROOT/Sources/OpenKey/macOS/build/Build/Products/Release/MacKeyViet.app"
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
ditto "$APP" "$STAGE/MacKeyViet.app"
ln -s /Applications "$STAGE/Applications"
cp "$ROOT/LICENSE" "$STAGE/LICENSE.txt"
cat > "$STAGE/HUONG DAN CAI DAT.txt" <<TXT
MacKeyViet $VERSION - Nghĩa Nguyễn

1. Kéo MacKeyViet vào thư mục Applications.
2. Mở MacKeyViet. Nếu macOS chặn: bấm Xong, vào Cài đặt hệ thống > Quyền riêng tư & Bảo mật,
   kéo xuống bấm "Vẫn mở".
3. Vào Quyền riêng tư & Bảo mật > Trợ năng, bật MacKeyViet. App tự khởi động lại.

Cập nhật từ bản cũ: thoát app, chép đè, chạy lệnh sau trong Terminal rồi cấp lại quyền Trợ năng:
   tccutil reset Accessibility local.mackeyviet.MacKeyViet

Mã nguồn (GPL-3.0): https://github.com/nghianguyen98/macvietkey
TXT
mkdir -p "$ROOT/dist"
hdiutil create -quiet -ov -volname "MacKeyViet $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO "$ROOT/dist/MacKeyViet.dmg"
echo "DMG XONG: $ROOT/dist/MacKeyViet.dmg (phien ban $VERSION)"
