//
//  SettingsWindow.swift
//  MacKeyViet: cua so cai dat moi (thanh ben + the nhom). Dot 1: trang "Bo go".
//

import AppKit
import SwiftUI

let accent = Color(.sRGB, red: 0xC8 / 255.0, green: 0x1E / 255.0, blue: 0x2B / 255.0, opacity: 1)
private let gold = Color(.sRGB, red: 1.0, green: 0xD6 / 255.0, blue: 0x5A / 255.0, opacity: 1)

// MARK: - Du lieu

final class SettingsModel: ObservableObject {
    @Published private(set) var revision = 0
    @Published var recording: HotKeyTarget?
    @Published var page: SettingsPage = .typing
    private var timer: Timer?
    private var keyMonitor: Any?
    private var lastSnapshot = ""

    // Cai dat con doi tu menu, phim tat, cua so cu: doc lai moi giay khi cua so dang mo.
    func startRefreshing() {
        stopRefreshing()
        refresh()
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in self?.refreshIfChanged() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stopRefreshing() {
        timer?.invalidate()
        timer = nil
        stopRecording()
    }

    func refresh() {
        lastSnapshot = snapshot()
        revision += 1
    }

    private func refreshIfChanged() {
        if snapshot() != lastSnapshot { refresh() }
    }

    private func snapshot() -> String {
        let keys = ["FreeMark", "Spelling", "ModernOrthography", "RestoreIfInvalidWord", "FixRecommendBrowser",
                    "UseSmartSwitchKey", "UpperCaseFirstChar", "vTempOffSpelling", "vAllowConsonantZFWJ",
                    "vRememberCode", "vOtherLanguage", "vTempOffOpenKey", "SendKeyStepByStep",
                    "vFixChromiumBrowser", "vPerformLayoutCompat", "UseMacro", "UseMacroInEnglishMode",
                    "vAutoCapsMacro", "QuickTelex", "vQuickStartConsonant", "vQuickEndConsonant",
                    "RunOnStartup", "ShowUIOnStartup", "GrayIcon", "vShowIconOnDock"]
        let flags = keys.map { MKVSettingsBridge.bool(forKey: $0) ? "1" : "0" }.joined()
        let modifiers = [0x100, 0x200, 0x400, 0x800, 0x8000]
            .map { MKVSettingsBridge.switchKeyHasFlag($0) ? "1" : "0" }.joined()
        return [flags, modifiers, MKVSettingsBridge.switchKeyName, "\(MKVSettingsBridge.vietnamese)",
                "\(MKVSettingsBridge.inputType)", "\(MKVSettingsBridge.codeTable)",
                "\(MKVSettingsBridge.engineHealthy)", "\(MKVSettingsBridge.accessibilityGranted)",
                MKVSettingsBridge.secureInputApp ?? ""].joined(separator: "|")
    }

    func binding(_ key: String) -> Binding<Bool> {
        Binding(get: { MKVSettingsBridge.bool(forKey: key) },
                set: { MKVSettingsBridge.setBool($0, forKey: key); self.refresh() })
    }

    func flag(_ value: Int) -> Binding<Bool> {
        Binding(get: { MKVSettingsBridge.switchKeyHasFlag(value) },
                set: { MKVSettingsBridge.setSwitchKeyFlag(value, on: $0); self.refresh() })
    }

    var vietnamese: Binding<Bool> {
        Binding(get: { MKVSettingsBridge.vietnamese },
                set: { MKVSettingsBridge.vietnamese = $0; self.refresh() })
    }
    var inputType: Binding<Int> {
        Binding(get: { MKVSettingsBridge.inputType },
                set: { MKVSettingsBridge.inputType = $0; self.refresh() })
    }
    var codeTable: Binding<Int> {
        Binding(get: { MKVSettingsBridge.codeTable },
                set: { MKVSettingsBridge.codeTable = $0; self.refresh() })
    }

    // Bam phim moi cho phim tat. Delete: bo phim ky tu. Esc: huy.
    func startRecording(_ target: HotKeyTarget) {
        stopRecording()
        recording = target
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            switch event.keyCode {
            case 53:
                break
            case 51, 117:
                target.clear()
            case 49:
                target.set(keyCode: 49, character: 49)
            default:
                guard let scalar = event.charactersIgnoringModifiers?.lowercased().unicodeScalars.first,
                      scalar.value > 32, scalar.value < 127 else { return nil }
                target.set(keyCode: event.keyCode, character: UInt16(scalar.value))
            }
            self.stopRecording()
            self.refresh()
            return nil
        }
    }

    func stopRecording() {
        if let monitor = keyMonitor { NSEvent.removeMonitor(monitor) }
        keyMonitor = nil
        recording = nil
    }
}

// MARK: - Phim tat

enum HotKeyTarget {
    case language, convert

    func hasFlag(_ flag: Int) -> Bool {
        self == .language ? MKVSettingsBridge.switchKeyHasFlag(flag) : MKVToolsBridge.convertHotKeyHasFlag(flag)
    }
    func setFlag(_ flag: Int, _ on: Bool) {
        if self == .language { MKVSettingsBridge.setSwitchKeyFlag(flag, on: on) }
        else { MKVToolsBridge.setConvertHotKeyFlag(flag, on: on) }
    }
    var keyName: String {
        self == .language ? MKVSettingsBridge.switchKeyName : MKVToolsBridge.convertHotKeyName
    }
    func set(keyCode: UInt16, character: UInt16) {
        if self == .language { MKVSettingsBridge.setSwitchKeyCode(keyCode, character: character) }
        else { MKVToolsBridge.setConvertHotKeyCode(keyCode, character: character) }
    }
    func clear() {
        if self == .language { MKVSettingsBridge.clearSwitchKey() }
        else { MKVToolsBridge.clearConvertHotKey() }
    }
}

struct HotKeyField: View {
    @ObservedObject var model: SettingsModel
    var target: HotKeyTarget

    var body: some View {
        let recording = model.recording == target
        HStack(spacing: 4) {
            cap("⌃", "Control", 0x100)
            cap("⌥", "Option", 0x200)
            cap("⌘", "Command", 0x400)
            cap("⇧", "Shift", 0x800)
            Button { recording ? model.stopRecording() : model.startRecording(target) } label: {
                Text(recording ? "Gõ phím…" : (target.keyName.isEmpty ? "Không" : target.keyName))
                    .font(.system(size: 12, design: .monospaced))
                    .frame(minWidth: 58, minHeight: 24)
                    .overlay(RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(recording ? accent : Color.primary.opacity(0.2)))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func cap(_ symbol: String, _ name: String, _ flag: Int) -> some View {
        KeyCap(symbol: symbol, name: name,
               isOn: Binding(get: { target.hasFlag(flag) }, set: { target.setFlag(flag, $0); model.refresh() }))
    }
}

// MARK: - Thanh phan

struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title = title {
                Text(title).font(.system(size: 12, weight: .medium)).foregroundColor(.secondary).padding(.leading, 4)
            }
            VStack(spacing: 0) { content }
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.09)))
        }
    }
}

struct Row<Control: View>: View {
    var title: String
    var detail: String? = nil
    var divider = true
    @ViewBuilder var control: Control

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    if let detail = detail {
                        Text(detail).font(.system(size: 11)).foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 12)
                control
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            if divider { Divider().padding(.leading, 12) }
        }
    }
}

struct SwitchRow: View {
    var title: String
    var detail: String? = nil
    var divider = true
    var isOn: Binding<Bool>

    var body: some View {
        Row(title: title, detail: detail, divider: divider) {
            Toggle(title, isOn: isOn).labelsHidden().toggleStyle(.switch).controlSize(.small).tint(accent)
        }
    }
}

struct KeyCap: View {
    var symbol: String
    var name: String
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            Text(symbol).font(.system(size: 14, weight: .medium))
                .frame(width: 28, height: 24)
                .foregroundColor(isOn ? .white : .primary)
                .background(RoundedRectangle(cornerRadius: 6).fill(isOn ? accent : Color.primary.opacity(0.07)))
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityValue(isOn ? "bật" : "tắt")
    }
}

struct StatusCard: View {
    @ObservedObject var model: SettingsModel

    private var state: (text: String, color: Color, icon: String, advice: String?) {
        if !MKVSettingsBridge.accessibilityGranted {
            return ("Chưa có quyền Trợ năng", .orange, "exclamationmark.triangle.fill",
                    "Bật MacKeyViet trong Quyền riêng tư & Bảo mật → Trợ năng.")
        }
        if !MKVSettingsBridge.engineHealthy {
            return ("Bộ gõ đang tạm ngừng", .red, "xmark.octagon.fill", nil)
        }
        if let app = MKVSettingsBridge.secureInputApp {
            return ("\(app) đang khóa bàn phím", .orange, "lock.fill", MKVSettingsBridge.secureInputAdvice(for: app))
        }
        return ("Bộ gõ hoạt động bình thường", .green, "checkmark.circle.fill", nil)
    }

    var body: some View {
        let state = self.state
        let vietnamese = MKVSettingsBridge.vietnamese
        Card(title: nil) {
            HStack(spacing: 12) {
                Text(vietnamese ? "Vi" : "En")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundColor(vietnamese ? gold : .primary)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 11).fill(vietnamese ? accent : Color.primary.opacity(0.08)))
                VStack(alignment: .leading, spacing: 3) {
                    Text(vietnamese ? "Đang gõ tiếng Việt" : "Đang gõ tiếng Anh").font(.system(size: 15, weight: .semibold))
                    Label(state.text, systemImage: state.icon).font(.system(size: 12)).foregroundColor(state.color)
                    if let advice = state.advice {
                        Text(advice).font(.system(size: 11)).foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
                if state.color != .green {
                    Button("Khởi động lại") { MKVSettingsBridge.restartEngine(); model.refresh() }
                }
                Toggle("Gõ tiếng Việt", isOn: model.vietnamese).labelsHidden().toggleStyle(.switch).tint(accent)
            }
            .padding(12)
        }
    }
}

// MARK: - Trang "Bo go"

struct TypingPage: View {
    @ObservedObject var model: SettingsModel
    @State private var sample = ""

    var body: some View {
        let spelling = MKVSettingsBridge.bool(forKey: "Spelling")
        VStack(alignment: .leading, spacing: 16) {
            StatusCard(model: model)

            Card(title: "Gõ thử") {
                TextField("Gõ vào đây để thử cài đặt, ví dụ: tieengs Vieetj", text: $sample)
                    .textFieldStyle(.plain)
                    .padding(12)
            }

            Card(title: "Kiểu gõ và bảng mã") {
                Row(title: "Kiểu gõ") {
                    Picker("Kiểu gõ", selection: model.inputType) {
                        Text("Telex").tag(0)
                        Text("VNI").tag(1)
                        Text("Simple 1").tag(2)
                        Text("Simple 2").tag(3)
                    }
                    .labelsHidden().pickerStyle(.segmented).fixedSize()
                }
                Row(title: "Bảng mã") {
                    Picker("Bảng mã", selection: model.codeTable) {
                        ForEach(Array(MKVSettingsBridge.codeTableNames.enumerated()), id: \.offset) { index, name in
                            Text(name).tag(index)
                        }
                    }
                    .labelsHidden().fixedSize()
                }
                Row(title: "Phím chuyển Việt/Anh", detail: "Bấm ô phím rồi gõ phím mới. Delete để chỉ dùng phím bổ trợ.") {
                    HotKeyField(model: model, target: .language)
                }
                SwitchRow(title: "Kêu beep khi chuyển", divider: false, isOn: model.flag(0x8000))
            }

            Card(title: "Chính tả") {
                SwitchRow(title: "Kiểm tra chính tả", isOn: model.binding("Spelling"))
                Group {
                    SwitchRow(title: "Tự khôi phục phím với từ sai", isOn: model.binding("RestoreIfInvalidWord"))
                    SwitchRow(title: "Cho phép \"z w j f\" làm phụ âm", isOn: model.binding("vAllowConsonantZFWJ"))
                    SwitchRow(title: "Tạm tắt chính tả bằng phím ⌃", isOn: model.binding("vTempOffSpelling"))
                }
                .disabled(!spelling)
                SwitchRow(title: "Đặt dấu oà, uý", detail: "Thay vì òa, úy", isOn: model.binding("ModernOrthography"))
                SwitchRow(title: "Cho phép bỏ dấu tự do", isOn: model.binding("FreeMark"))
                SwitchRow(title: "Viết hoa chữ cái đầu câu", divider: false, isOn: model.binding("UpperCaseFirstChar"))
            }

            Card(title: "Chuyển chế độ") {
                SwitchRow(title: "Chuyển chế độ thông minh", detail: "Nhớ Việt hay Anh theo từng ứng dụng",
                          isOn: model.binding("UseSmartSwitchKey"))
                SwitchRow(title: "Tự ghi nhớ bảng mã theo ứng dụng", isOn: model.binding("vRememberCode"))
                SwitchRow(title: "Tạm tắt bộ gõ bằng phím ⌘", isOn: model.binding("vTempOffOpenKey"))
                SwitchRow(title: "Tắt tiếng Việt khi bàn phím hệ thống khác tiếng Anh", divider: false,
                          isOn: model.binding("vOtherLanguage"))
            }

            Card(title: "Tương thích ứng dụng") {
                SwitchRow(title: "Sửa lỗi gợi ý", detail: "Trình duyệt, Excel,…", isOn: model.binding("FixRecommendBrowser"))
                SwitchRow(title: "Sửa lỗi trên Chromium (beta)", detail: "Bật nếu thanh địa chỉ Chrome bị lặp chữ",
                          isOn: model.binding("vFixChromiumBrowser"))
                    .disabled(!MKVSettingsBridge.bool(forKey: "FixRecommendBrowser"))
                SwitchRow(title: "Gửi từng phím", detail: "Bật nếu một ứng dụng bị lỗi chữ", isOn: model.binding("SendKeyStepByStep"))
                SwitchRow(title: "Tương thích bàn phím Dvorak, Colemak,…", divider: false,
                          isOn: model.binding("vPerformLayoutCompat"))
            }
        }
    }
}

// MARK: - Khung cua so

enum SettingsPage: Int, CaseIterable {
    case typing, macro, convert, system, about

    var title: String {
        switch self {
        case .typing: return "Bộ gõ"
        case .macro: return "Gõ tắt"
        case .convert: return "Chuyển mã"
        case .system: return "Hệ thống"
        case .about: return "Giới thiệu"
        }
    }
    var icon: String {
        switch self {
        case .typing: return "keyboard"
        case .macro: return "text.badge.plus"
        case .convert: return "arrow.left.arrow.right"
        case .system: return "gearshape"
        case .about: return "info.circle"
        }
    }
}

struct SettingsRootView: View {
    @ObservedObject var model: SettingsModel
    var scrolls = true

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            Group {
                if scrolls {
                    ScrollView { page.padding(20) }.id(model.page)
                } else {
                    page.padding(20)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .ignoresSafeArea()
        .font(.system(size: 13))
    }

    @ViewBuilder private var page: some View {
        switch model.page {
        case .typing: TypingPage(model: model)
        case .macro: MacroPage(model: model)
        case .convert: ConvertPage(model: model)
        case .system: SystemPage(model: model)
        case .about: AboutPage()
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(SettingsPage.allCases, id: \.self) { item($0) }
            Spacer()
            Text(MKVSettingsBridge.versionString).font(.system(size: 11)).foregroundColor(.secondary)
            Text("© 2026 Nghĩa Nguyễn").font(.system(size: 11)).foregroundColor(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.top, 44)
        .padding(.bottom, 12)
        .frame(width: 180, alignment: .leading)
        .frame(maxHeight: .infinity)
        .background(ZStack { Color(nsColor: .windowBackgroundColor); Color.primary.opacity(0.045) })
    }

    private func item(_ page: SettingsPage) -> some View {
        let selected = model.page == page
        return Button {
            model.stopRecording()
            model.page = page
        } label: {
            HStack(spacing: 8) {
                Image(systemName: page.icon).frame(width: 18)
                Text(page.title)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .foregroundColor(selected ? .white : .primary)
            .background(RoundedRectangle(cornerRadius: 7).fill(selected ? accent : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

@objc(MKVSettingsWindowController)
final class SettingsWindowController: NSObject, NSWindowDelegate {
    @objc static let shared = SettingsWindowController()
    private let model = SettingsModel()
    private var window: NSWindow?

    @objc func showPage(_ index: Int) {
        model.page = SettingsPage(rawValue: index) ?? .typing
        show()
    }

    @objc func show() {
        if window == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 740, height: 640),
                                  styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                                  backing: .buffered, defer: false)
            window.title = "MacKeyViet"
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isReleasedWhenClosed = false
            window.delegate = self
            let host = NSHostingView(rootView: SettingsRootView(model: model))
            host.sizingOptions = []   // kich thuoc cua so khong chay theo chieu cao noi dung
            window.contentView = host
            window.contentMinSize = NSSize(width: 700, height: 480)
            window.center()
            self.window = window
        }
        model.startRefreshing()
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
        window?.makeKeyAndOrderFront(nil)
    }

    @objc func close() {
        window?.close()
    }

    func windowWillClose(_ notification: Notification) {
        model.stopRefreshing()
    }

    func windowDidResignKey(_ notification: Notification) {
        model.stopRecording()
    }
}
