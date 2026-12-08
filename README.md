# MacKeyViet

Bộ gõ tiếng Việt cho macOS của **Nghĩa Nguyễn**, phát triển từ [OpenKey](https://github.com/tuyenvm/OpenKey) của Mai Vũ Tuyên.
Giấy phép **GPL-3.0** (xem [LICENSE](LICENSE)).

## Tải về và cài

**[Tải MacKeyViet.dmg](https://github.com/nghianguyen98/macvietkey/releases/latest/download/MacKeyViet.dmg)** (chạy trên cả Apple Silicon và Intel) · [Các bản phát hành](https://github.com/nghianguyen98/macvietkey/releases)

1. Mở file `.dmg`, kéo **MacKeyViet** vào **Applications**.
2. Mở MacKeyViet. App chưa được Apple công chứng nên lần đầu macOS sẽ chặn: bấm **Xong**, vào
   **Cài đặt hệ thống → Quyền riêng tư & Bảo mật**, kéo xuống và bấm **Vẫn mở**.
3. Cấp quyền: **Quyền riêng tư & Bảo mật → Trợ năng**, bật MacKeyViet. App tự khởi động lại.
4. Nếu đang dùng bộ gõ khác (OpenKey, EVKey…), hãy thoát và bỏ nó khỏi mục đăng nhập.

**Cập nhật từ bản cũ:** thoát app, kéo bản mới đè lên, chạy
`tccutil reset Accessibility local.mackeyviet.MacKeyViet` trong Terminal rồi cấp lại quyền Trợ năng.

- Phiên bản hiện tại: **3.5.3** (build 57)
- Yêu cầu: macOS 13 trở lên. Đã dùng trên macOS 27, MacBook M4; build bằng Xcode 27.2
- Chi tiết thay đổi theo phiên bản: [MACKEYVIET.md](MACKEYVIET.md)

![Trang Bộ gõ (ảnh dựng thử)](Tools/settings-preview.png)

![Các trang còn lại (ảnh dựng thử)](Tools/settings-pages.png)

## Tự build từ mã nguồn

```bash
sh Tools/build.sh
```

App nằm ở `Sources/OpenKey/macOS/build/Build/Products/Release/MacKeyViet.app`.

1. Thoát MacKeyViet đang chạy (và OpenKey cũ nếu có).
2. Chép app vào `/Applications`, rồi mở.
3. Cấp quyền: **Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Trợ năng**, thêm và bật MacKeyViet.
   App tự khởi động lại sau khi được cấp quyền.

### Sau mỗi lần build lại

App ký ad-hoc nên macOS coi mỗi bản build là một app mới. Xóa quyền cũ rồi thêm lại:

```bash
tccutil reset Accessibility local.mackeyviet.MacKeyViet
```

## Khi bị lỗi

| Hiện tượng | Cách xử lý |
|---|---|
| Gõ ra nguyên Telex, biểu tượng ô cam ⚠︎ | Một app đang bật Secure Input. Rời ô mật khẩu hoặc đóng app đó. Nếu là `loginwindow`: ⌃⌘Q rồi mở khóa bằng mật khẩu |
| Đã bật quyền Trợ năng mà app vẫn chờ | Quyền cũ còn lưu chữ ký bản trước: chạy `tccutil reset` ở trên rồi thêm lại |
| Lặp chữ ở thanh địa chỉ Chrome | Bật "Sửa lỗi gợi ý" và thử "Sửa lỗi trên Chromium (beta)"; nếu vẫn lỗi thử "Gửi từng phím". Không chạy cùng lúc hai bộ gõ |
| Không thấy biểu tượng trên máy có tai thỏ | Thanh menu quá đầy; ⌘-kéo để sắp xếp. Kiểm tra thêm Cài đặt hệ thống → Thanh menu |
| Chỉ một app không gõ được tiếng Việt | App đang được nhớ ở chế độ Anh ("Chuyển chế độ thông minh"): đổi lại bằng phím chuyển |

Nhật ký chẩn đoán: `~/Library/Logs/MacKeyViet.log`.

## Test

```bash
sh Tests/run.sh
```

Gồm test engine Telex/VNI (có AddressSanitizer), logic cảnh báo Secure Input, cầu nối cài đặt, bảng gõ tắt
và chuyển mã. Chưa có test cho việc bung gõ tắt khi đang gõ, các bảng mã cũ và Simple Telex.

## Cấu trúc

| Đường dẫn | Nội dung |
|---|---|
| `Sources/OpenKey/engine` | Engine gõ (C++) |
| `Sources/OpenKey/macOS/ModernKey` | App macOS (ObjC/ObjC++, SwiftUI) |
| `.../ModernKey/Settings*.swift` | Cửa sổ cài đặt |
| `.../ModernKey/MKV*Bridge.*` | Cầu nối SwiftUI với cài đặt và engine |
| `.../ModernKey/MKVSecureInputPolicy.h` | Quy tắc cảnh báo Secure Input |
| `Tests/` | Test |
| `Tools/build.sh` | Build Release |
| `Tools/make-dmg.sh` | Build và đóng gói `dist/MacKeyViet.dmg` |
| `Tools/make_icon.swift` | Vẽ lại logo (cách dùng ghi ở đầu file) |

## Việc còn lại

- Gỡ code và storyboard của các cửa sổ cũ (không còn được mở).
- Thêm trang quản lý chế độ gõ theo ứng dụng, màn hình hướng dẫn cấp quyền lần đầu.
- Ý tưởng khác: nhập cài đặt từ OpenKey cũ, sao lưu và khôi phục cài đặt.
- Chưa kiểm chứng trên app thật: cảnh báo và thông báo Secure Input; một số thao tác ở cửa sổ cài đặt mới.
