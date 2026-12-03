//
//  SettingsPages.swift
//  MacKeyViet: cac trang Go tat, Chuyen ma, He thong, Gioi thieu.
//

import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Go tat

struct MacroPage: View {
    @ObservedObject var model: SettingsModel
    @State private var name = ""
    @State private var content = ""
    @State private var search = ""
    @State private var macros: [MKVMacro] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Card(title: "Gõ tắt") {
                SwitchRow(title: "Cho phép gõ tắt", isOn: model.binding("UseMacro"))
                SwitchRow(title: "Gõ tắt cả khi tắt gõ tiếng Việt", isOn: model.binding("UseMacroInEnglishMode"))
                SwitchRow(title: "Tự động viết hoa theo phím tắt", divider: false, isOn: model.binding("vAutoCapsMacro"))
            }

            Card(title: "Gõ nhanh") {
                SwitchRow(title: "Gõ nhanh Telex", detail: "cc=ch, gg=gi, kk=kh, nn=ng, qq=qu, pp=ph, tt=th",
                          isOn: model.binding("QuickTelex"))
                SwitchRow(title: "Gõ tắt phụ âm đầu", detail: "f→ph, j→gi, w→qu", isOn: model.binding("vQuickStartConsonant"))
                SwitchRow(title: "Gõ tắt phụ âm cuối", detail: "g→ng, h→nh, k→ch", divider: false,
                          isOn: model.binding("vQuickEndConsonant"))
            }

            Card(title: "Bảng gõ tắt (\(macros.count) mục)") {
                HStack(spacing: 8) {
                    TextField("Từ tắt, ví dụ: vn", text: $name).frame(width: 130)
                    TextField("Nội dung, ví dụ: Việt Nam", text: $content).onSubmit(save)
                    Button(MKVToolsBridge.hasMacro(name) ? "Sửa" : "Thêm", action: save)
                        .disabled(name.isEmpty || content.isEmpty)
                    Button("Xóa", role: .destructive, action: remove)
                        .disabled(!MKVToolsBridge.hasMacro(name))
                }
                .textFieldStyle(.roundedBorder)
                .padding(12)
                Divider()
                if macros.count > 8 {
                    TextField("Tìm trong bảng…", text: $search)
                        .textFieldStyle(.plain).padding(.horizontal, 12).padding(.vertical, 8)
                    Divider()
                }
                if macros.isEmpty {
                    Text("Chưa có mục nào. Nhập từ tắt và nội dung ở trên rồi bấm Thêm.")
                        .font(.system(size: 12)).foregroundColor(.secondary).padding(16)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(filtered, id: \.name) { macro in
                            Button {
                                name = macro.name
                                content = macro.content
                            } label: {
                                HStack(spacing: 12) {
                                    Text(macro.name).font(.system(size: 12, design: .monospaced))
                                        .frame(width: 130, alignment: .leading)
                                    Text(macro.content).lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .background(macro.name == name ? accent.opacity(0.14) : Color.clear)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Divider()
                HStack {
                    Button("Nạp từ file…", action: importFile)
                    Button("Xuất ra file…", action: exportFile).disabled(macros.isEmpty)
                    Spacer()
                }
                .padding(12)
            }
        }
        .onAppear(perform: reload)
    }

    private var filtered: [MKVMacro] {
        search.isEmpty ? macros : macros.filter {
            $0.name.localizedCaseInsensitiveContains(search) || $0.content.localizedCaseInsensitiveContains(search)
        }
    }

    private func reload() { macros = MKVToolsBridge.macros() }

    private func save() {
        if MKVToolsBridge.saveMacro(name, content: content) {
            name = ""
            content = ""
            reload()
        }
    }

    private func remove() {
        if MKVToolsBridge.deleteMacro(name) {
            name = ""
            content = ""
            reload()
        }
    }

    private func importFile() {
        let panel = NSOpenPanel()
        panel.message = "Chọn file dữ liệu gõ tắt"
        panel.allowedContentTypes = [.plainText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let alert = NSAlert()
        alert.messageText = "Giữ lại dữ liệu gõ tắt hiện tại?"
        alert.addButton(withTitle: "Giữ lại")
        alert.addButton(withTitle: "Thay thế")
        alert.addButton(withTitle: "Hủy")
        let answer = alert.runModal()
        guard answer != .alertThirdButtonReturn else { return }
        MKVToolsBridge.importMacros(fromPath: url.path, keepExisting: answer == .alertFirstButtonReturn)
        reload()
    }

    private func exportFile() {
        let panel = NSSavePanel()
        panel.message = "Chọn nơi lưu dữ liệu gõ tắt"
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "MacKeyVietMacro"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        MKVToolsBridge.exportMacros(toPath: url.path)
    }
}

// MARK: - Chuyen ma

struct ConvertPage: View {
    @ObservedObject var model: SettingsModel
    @State private var result: (text: String, ok: Bool)?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Card(title: "Bảng mã") {
                Row(title: "Bảng mã nguồn") {
                    codePicker(Binding(get: { MKVToolsBridge.fromCode },
                                       set: { MKVToolsBridge.fromCode = $0; model.refresh() }))
                }
                Row(title: "Bảng mã đích") {
                    codePicker(Binding(get: { MKVToolsBridge.toCode },
                                       set: { MKVToolsBridge.toCode = $0; model.refresh() }))
                }
                Row(title: "Đổi chiều", divider: false) {
                    Button { MKVToolsBridge.swapCodes(); model.refresh() } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                    .help("Đổi chỗ bảng mã nguồn và đích")
                }
            }

            Card(title: "Tùy chọn") {
                Row(title: "Chữ hoa, chữ thường") {
                    Picker("Chữ hoa, chữ thường", selection: Binding(get: { MKVToolsBridge.letterCase },
                                                          set: { MKVToolsBridge.letterCase = $0; model.refresh() })) {
                        Text("Giữ nguyên").tag(0)
                        Text("CHỮ HOA").tag(1)
                        Text("chữ thường").tag(2)
                        Text("Hoa chữ đầu câu").tag(3)
                        Text("Hoa Mỗi Từ").tag(4)
                    }
                    .labelsHidden().fixedSize()
                }
                SwitchRow(title: "Loại bỏ dấu", isOn: Binding(get: { MKVToolsBridge.removeMarks },
                                                              set: { MKVToolsBridge.removeMarks = $0; model.refresh() }))
                SwitchRow(title: "Thông báo khi chuyển mã bằng phím tắt", divider: false,
                          isOn: Binding(get: { MKVToolsBridge.alertWhenDone },
                                        set: { MKVToolsBridge.alertWhenDone = $0; model.refresh() }))
            }

            Card(title: "Phím chuyển mã nhanh") {
                Row(title: "Tổ hợp phím", detail: "Bấm ô phím rồi gõ phím mới. Delete để chỉ dùng phím bổ trợ.", divider: false) {
                    HotKeyField(model: model, target: .convert)
                }
            }

            Card(title: "Chuyển mã văn bản trong clipboard") {
                HStack(spacing: 12) {
                    Button("Chuyển mã ngay") {
                        let ok = MKVToolsBridge.convertClipboard()
                        result = (ok ? "Đã chuyển. Dán để lấy kết quả." : "Clipboard chưa có văn bản. Sao chép trước đã.", ok)
                    }
                    .buttonStyle(.borderedProminent).tint(accent)
                    if let result = result {
                        Text(result.text).font(.system(size: 12)).foregroundColor(result.ok ? .green : .orange)
                    }
                    Spacer()
                }
                .padding(12)
            }
        }
    }

    private func codePicker(_ selection: Binding<Int>) -> some View {
        Picker("Bảng mã", selection: selection) {
            ForEach(Array(MKVSettingsBridge.codeTableNames.enumerated()), id: \.offset) { index, name in
                Text(name).tag(index)
            }
        }
        .labelsHidden().fixedSize()
    }
}

// MARK: - He thong

struct SystemPage: View {
    @ObservedObject var model: SettingsModel
    @State private var confirmReset = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            StatusCard(model: model)

            Card(title: "Khởi động và hiển thị") {
                SwitchRow(title: "Khởi động cùng macOS",
                          isOn: Binding(get: { MKVSettingsBridge.runOnStartup },
                                        set: { MKVSettingsBridge.runOnStartup = $0; model.refresh() }))
                SwitchRow(title: "Mở cửa sổ này khi khởi động",
                          isOn: Binding(get: { MKVSettingsBridge.showWindowOnStartup },
                                        set: { MKVSettingsBridge.showWindowOnStartup = $0; model.refresh() }))
                SwitchRow(title: "Biểu tượng đơn sắc trên thanh menu",
                          isOn: Binding(get: { MKVSettingsBridge.grayIcon },
                                        set: { MKVSettingsBridge.grayIcon = $0; model.refresh() }))
                SwitchRow(title: "Hiện biểu tượng trên thanh Dock", divider: false,
                          isOn: Binding(get: { MKVSettingsBridge.showDockIcon },
                                        set: {
                                            MKVSettingsBridge.showDockIcon = $0
                                            model.refresh()
                                            DispatchQueue.main.async { SettingsWindowController.shared.show() }
                                        }))
            }

            Card(title: "Chẩn đoán") {
                Row(title: "Nhật ký", detail: "~/Library/Logs/MacKeyViet.log") {
                    Button("Mở nhật ký") { MKVSettingsBridge.openLog() }
                }
                Row(title: "Quyền Trợ năng", detail: MKVSettingsBridge.accessibilityGranted ? "Đã cấp" : "Chưa cấp") {
                    Button("Mở Cài đặt hệ thống") { MKVSettingsBridge.openAccessibilitySettings() }
                }
                Row(title: "Bộ gõ", divider: false) {
                    Button("Khởi động lại bộ gõ") { MKVSettingsBridge.restartEngine(); model.refresh() }
                }
            }

            HStack {
                Button("Khôi phục mặc định…") { confirmReset = true }
                Spacer()
                Button("Thoát MacKeyViet", role: .destructive) { NSApp.terminate(nil) }
            }
        }
        .alert("Thiết lập lại cấu hình mặc định?", isPresented: $confirmReset) {
            Button("Thiết lập lại", role: .destructive) { MKVSettingsBridge.restoreDefaults(); model.refresh() }
            Button("Hủy", role: .cancel) {}
        }
    }
}

// MARK: - Gioi thieu

struct AboutPage: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 112, height: 112)
            VStack(spacing: 4) {
                Text("MacKeyViet").font(.system(size: 28, weight: .bold))
                Text("Bộ gõ tiếng Việt cho macOS").foregroundColor(.secondary)
                Text(MKVSettingsBridge.versionString).font(.system(size: 12)).foregroundColor(.secondary)
            }
            Card(title: nil) {
                Row(title: "Phát triển bởi") { Text("Nghĩa Nguyễn").fontWeight(.semibold) }
                Row(title: "Phát triển từ") { Text("OpenKey © 2019 Mai Vũ Tuyên") }
                Row(title: "Giấy phép") { Text("GPL-3.0") }
                Row(title: "Mã nguồn", divider: false) {
                    Link("github.com/nghianguyen98/macvietkey",
                         destination: URL(string: "https://github.com/nghianguyen98/macvietkey")!)
                }
            }
            Text("© 2026 Nghĩa Nguyễn").font(.system(size: 11)).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
    }
}
