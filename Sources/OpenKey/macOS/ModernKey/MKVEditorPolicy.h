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
