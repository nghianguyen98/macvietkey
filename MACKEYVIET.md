# MacKeyViet

Bộ gõ tiếng Việt cho macOS, phát triển từ [OpenKey](https://github.com/tuyenvm/OpenKey) của Mai Vũ Tuyên.
Giấy phép: **GPL-3.0** (giống bản gốc). Bộ gõ (engine Telex/VNI, bảng mã, gõ tắt) được giữ nguyên.

## Phiên bản 3.5.3

- Sửa mất chữ trong Word Online khi xuống dòng: tự bật "gửi từng phím" riêng cho tab Word Online
  (nhận qua địa chỉ hoặc tiêu đề cửa sổ). App khác giữ nguyên.

## Phiên bản 3.5.2

- Sửa lặp chữ trong Google Docs/Slides (ví dụ "daiài"): app nhận ra tab qua tiêu đề cửa sổ và chỉ dùng phím
  xóa thường, không chèn "ký tự rỗng". Thanh địa chỉ và trang khác giữ nguyên. Nhật ký ghi khi bật/tắt chế độ này.

## Phiên bản 3.5.1

- Khi quyền Trợ năng bị thu hồi lúc app đang chạy, app gỡ event tap và hiện lại hướng dẫn cấp quyền,
  thay vì liên tục bật lại (có thể làm khựng bàn phím và chuột).

## Phiên bản 3.5.0: toàn bộ cài đặt trong một cửa sổ

- Các trang **Gõ tắt** (gồm cả bảng gõ tắt), **Chuyển mã**, **Hệ thống**, **Giới thiệu** hiện ngay trong cửa sổ
  mới; không còn bật cửa sổ cũ. Các mục tương ứng trên menu cũng mở đúng trang đó.
- Thêm `MKVToolsBridge` và `SettingsPages.swift`, kèm test cho bảng gõ tắt và chuyển mã.
- Sửa: nút đổi chiều bảng mã nay được lưu lại.

## Phiên bản 3.4.1

- Ghi tên người phát triển **Nghĩa Nguyễn** trong cửa sổ Giới thiệu, cửa sổ cài đặt và thông tin bản quyền.

## Đóng gói

`sh Tools/make-dmg.sh` tạo `dist/MacKeyViet.dmg` (universal, ký ad-hoc, chưa công chứng).

## Phiên bản 3.4.0: giao diện cài đặt mới (đợt 1)

- Cửa sổ cài đặt viết bằng SwiftUI (`SettingsWindow.swift`): thanh bên, thẻ nhóm, công tắc, tự theo
  giao diện sáng/tối. Trang **Bộ gõ** có thẻ trạng thái và ô gõ thử.
- `MKVSettingsBridge` nối giao diện mới với cài đặt và engine cũ; có test trong `Tests/`.
- Các trang Gõ tắt, Hệ thống, Chuyển mã, Giới thiệu tạm thời vẫn mở cửa sổ cũ.

## Phiên bản 3.3.0

- **Cảnh báo Nhập an toàn ngay trên thanh menu.** Bàn phím bị khóa liên tục 4 giây thì biểu tượng đổi
  thành ô cam ⚠︎ (di chuột vào để xem cách xử lý); quá 20 giây thì gửi một thông báo (macOS sẽ hỏi quyền
  ở lần đầu). Không cảnh báo khi màn hình đang khóa.
- Thêm `Tools/build.sh` để build Release (vẫn ký ad-hoc).

## Phiên bản 3.2.2

- Logo mới: ô bo góc nền đỏ chuyển sắc, chữ **V** trắng với dấu mũ và dấu sắc màu vàng.
  Vẽ bằng `Tools/make_icon.swift` (cách tạo lại `Icon.icns` ghi ở đầu file).
- Biểu tượng thanh menu dùng cùng bảng màu: **Vi** đỏ chữ vàng, **En** ô viền tự đổi màu theo thanh menu.

## Phiên bản 3.2.1
- Sửa nền trắng sau thanh tab trong cửa sổ cài đặt.
- Biểu tượng thanh menu: lần chạy đầu xin vị trí sát bên phải để không bị đẩy vào vùng tai thỏ; nhật ký
  ghi lại vị trí biểu tượng (dòng "Bieu tuong menu: ...").
- Sửa lỗi engine đọc tràn mảng khi gõ "w", "[", "]" ở đầu từ.
- Sửa lưu nhầm "SwitchKeyStatus" và "SendKeyStepByStep" khi nạp cấu hình mặc định.
- Thay các API đã bị loại bỏ, hết cảnh báo khi build.
- Thêm test cho engine Telex/VNI: `sh Tests/run.sh`.

## Phiên bản 3.2.0: cập nhật cho macOS mới (tới macOS 27 Golden Gate)
- Yêu cầu **macOS 13 trở lên** (Xcode mới không còn build cho macOS 11).
- **Phát hiện "Nhập an toàn" (Secure Input).** Khi một app bật chế độ này (ô mật khẩu, trình quản lý mật khẩu,
  "Secure Keyboard Entry" của Terminal...), macOS không gửi phím cho bất kỳ bộ gõ nào. Đây là nguyên nhân rất
  phổ biến của lỗi "tự nhiên không gõ được tiếng Việt". Menu sẽ hiện dòng cam "⚠︎ <tên app> đang khóa bàn phím",
  và "Tình trạng bộ gõ…" sẽ hướng dẫn cách xử lý.
- **Cấp quyền Trợ năng dễ hơn.** App mở thẳng đúng trang Cài đặt, rồi tự khởi động lại khi bạn cấp quyền
  xong, không bắt bạn thoát và mở lại app.
- Dùng API mới thay cho API đã bị Apple loại bỏ dần (`SMAppService`, `NSApp activate`, `openURL`); gỡ hẳn
  phần code cập nhật cũ.
- Chỉ cho phép chạy một bản MacKeyViet cùng lúc.

## Phiên bản 3.1.0: giao diện mới
- Biểu tượng trên thanh menu: ô chữ **Vi** màu đỏ khi gõ tiếng Việt, **En** màu xám khi gõ tiếng Anh.
  Bật "Biểu tượng đơn sắc" nếu muốn biểu tượng hòa theo màu thanh menu.
- Menu sắp xếp lại, có biểu tượng SF Symbols, dòng trạng thái bộ gõ (xanh: đang hoạt động, đỏ: tạm ngừng)
  và mục "Khởi động lại bộ gõ" tô đỏ.
- Mọi cửa sổ dùng giao diện tối, thanh tiêu đề trong suốt, màu nhấn đỏ (#E5333F) cho nút và ô chọn.
  Nếu ô chọn vẫn màu xanh: Cài đặt hệ thống → Giao diện → Màu nhấn → chọn "Nhiều màu".
- Đã gỡ các đường link không liên quan (Facebook, trang chủ, email) và toàn bộ code kết nối mạng.

## Phiên bản 3.0.0: những gì đã thay đổi so với OpenKey

### Sửa lỗi "đang gõ thì mất tiếng Việt, phải khởi động lại máy"
1. **Xử lý `kCGEventTapDisabledByTimeout` / `kCGEventTapDisabledByUserInput`.** macOS tự tắt event tap
   khi bộ gõ phản hồi chậm. OpenKey không xử lý sự kiện này nên bộ gõ ngừng hoạt động hẳn.
   MacKeyViet bật lại ngay lập tức. (`OpenKey.mm`, `OpenKeyManager.m`)
2. **Watchdog 2 giây.** Một bộ đếm giờ kiểm tra event tap còn sống không: nếu bị tắt thì bật lại,
   nếu hỏng thì tạo lại, và nếu tạo thất bại thì 10 giây sau thử lại.
3. **Ngủ/thức dậy.** OpenKey gỡ event tap khi máy ngủ và tạo lại khi máy thức; nếu lúc thức tạo thất bại
   thì bộ gõ chết luôn. MacKeyViet không gỡ tap khi ngủ, và khi máy thức, mở khóa màn hình hoặc đổi user
   thì kiểm tra rồi tự khôi phục.
4. **Lỗi bộ nhớ trong tùy chọn "Tắt tiếng Việt khi dùng bàn phím ngôn ngữ khác".** Code gốc gọi
   `TISCopyCurrentKeyboardInputSource()` ở mỗi phím (chậm, góp phần gây timeout), `CFRelease` nhầm
   một chuỗi không sở hữu (over-release) và rò rỉ bộ nhớ. Nay giá trị được lưu tạm và chỉ cập nhật
   khi đổi bàn phím.
5. Engine chỉ khởi tạo một lần. Event tap luôn gắn vào run loop chính.

### Tính năng mới
- Menu **"Khởi động lại bộ gõ"**: khôi phục ngay mà không cần thoát app hay khởi động lại máy.
- Menu **"Tình trạng bộ gõ..."**: xem bộ gõ có đang hoạt động không, số lần bị macOS tắt
  và số lần tự khôi phục, kèm nút mở nhật ký.
- **Nhật ký chẩn đoán** tại `~/Library/Logs/MacKeyViet.log`, tối đa 1MB.
- **Khởi động cùng máy** dùng `SMAppService` (macOS 13 trở lên), không cần app helper cũ.

### Khác
- Đổi tên thành MacKeyViet, bundle id `local.mackeyviet.MacKeyViet`, phiên bản 3.0.0.
- **Tắt tự cập nhật.** Trình cập nhật cũ sẽ tải OpenKey gốc đè lên MacKeyViet.
- Ký "Sign to Run Locally" (ad-hoc), không cần tài khoản Apple Developer. Yêu cầu macOS 13 trở lên.

## Cách build (cần Xcode)
1. Mở `Sources/OpenKey/macOS/OpenKey.xcodeproj` bằng Xcode.
2. Chọn scheme **OpenKey**, đích **My Mac**.
3. Menu **Product → Archive** (hoặc **Product → Build**, rồi **Product → Show Build Folder in Finder**).
   File tạo ra là `MacKeyViet.app`.
4. Chép `MacKeyViet.app` vào `/Applications`.
5. **Thoát và tắt OpenKey cũ** (bỏ khỏi Login Items), để không có hai bộ gõ cùng bắt phím.
6. Mở MacKeyViet, vào **Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Trợ năng** và bật MacKeyViet.
   - Nếu MacKeyViet đã có trong danh sách mà vẫn không gõ được: xóa nó (nút −), thêm lại, rồi mở lại app.
   - Vì app ký ad-hoc, **mỗi lần build lại** bạn cần cấp lại quyền Trợ năng như trên.

Lưu ý: cài đặt và bảng gõ tắt của OpenKey không tự chuyển sang, vì bundle id đã khác.
Bạn có thể xuất bảng gõ tắt từ OpenKey (Gõ tắt → Xuất) rồi nhập vào MacKeyViet.
