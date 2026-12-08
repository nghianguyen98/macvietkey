//
//  MKVEditorPolicy.h
//  MacKeyViet: nhan ra Google Docs/Slides trong trinh duyet, noi KHONG dung meo "ky tu rong".
//  Tach rieng de test duoc (Tests/EditorPolicyTests.m).
//

#import <Foundation/Foundation.h>

static inline BOOL MKVIsBrowserBundle(NSString* bundleId) {
    if (bundleId == nil) return NO;
    for (NSString* prefix in @[@"com.google.Chrome", @"com.apple.Safari", @"com.microsoft.edgemac", @"com.microsoft.Edge",
                               @"com.brave.Browser", @"org.mozilla.firefox", @"com.coccoc.", @"company.thebrowser.Browser",
                               @"com.vivaldi.Vivaldi", @"com.operasoftware.Opera"]) {
        if ([bundleId hasPrefix:prefix]) return YES;
    }
    return NO;
}

// title: tieu de cua so dang focus. focusedRole: vai tro (AX) cua o dang nhap.
// O mot dong (AXTextField, AXComboBox: thanh dia chi, o tim kiem) van can meo ky tu rong.
// Sheets khong nam trong danh sach: o tinh co tu dong goi y.
static inline BOOL MKVIsGoogleEditor(NSString* title, NSString* focusedRole) {
    if (title == nil) return NO;
    if ([focusedRole isEqualToString:@"AXTextField"] || [focusedRole isEqualToString:@"AXComboBox"]) return NO;
    NSString* normalized = title.precomposedStringWithCanonicalMapping;
    for (NSString* name in @[@"Google Docs", @"Google Tài liệu", @"Google Slides", @"Google Trang trình bày"]) {
        NSString* suffix = [@" - " stringByAppendingString:name.precomposedStringWithCanonicalMapping];
        if ([normalized containsString:suffix]) return YES;
    }
    return NO;
}

// Word Online (Word tren web) mat chu khi nhan ca cum ky tu trong mot su kien: can "gui tung phim".
// url: dia chi trang (AXDocument cua cua so), co the nil vi khong phai trinh duyet nao cung cung cap.
// Nhan nham chi lam gui phim cham hon mot chut, nen dieu kien tieu de co phan rong.
static inline BOOL MKVIsWordOnline(NSString* title, NSString* url, NSString* focusedRole) {
    if ([focusedRole isEqualToString:@"AXTextField"] || [focusedRole isEqualToString:@"AXComboBox"]) return NO;
    NSString* address = url.lowercaseString;
    if (address) {
        NSURL* parsed = [NSURL URLWithString:address];
        NSString* host = parsed.host ?: @"";
        if ([host isEqualToString:@"word.cloud.microsoft"] || [host hasPrefix:@"word-edit."] || [host hasPrefix:@"word-view."]) return YES;
        BOOL microsoft = [host hasSuffix:@".sharepoint.com"] || [host isEqualToString:@"onedrive.live.com"] ||
                         [host hasSuffix:@".officeapps.live.com"] || [host hasSuffix:@".office.com"] || [host hasSuffix:@".cloud.microsoft"];
        if (microsoft && ([address containsString:@"/:w:/"] || [address containsString:@".docx"] || [address containsString:@"wordeditorframe"])) return YES;
    }
    // (khong loai theo " - Google " vi moi tieu de cua Chrome deu co " - Google Chrome")
    if (title == nil || MKVIsGoogleEditor(title, nil)) return NO;
    if ([title.lowercaseString containsString:@".docx"] || [title containsString:@"Microsoft Word"] || [title containsString:@"Word for the web"]) return YES;
    // "Ten tai lieu - Word" (co the kem ten trinh duyet phia sau)
    return [title hasSuffix:@" - Word"] || [title containsString:@" - Word - "] || [title containsString:@" - Word – "];
}
