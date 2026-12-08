// Test cho MKVEditorPolicy.h
#import "MKVEditorPolicy.h"

static int passed = 0, failed = 0;
#define CHECK(x) do { if (x) passed++; else { failed++; printf("LOI dong %d: %s\n", __LINE__, #x); } } while (0)

int main(void) {
    @autoreleasepool {
        CHECK(MKVIsBrowserBundle(@"com.google.Chrome"));
        CHECK(MKVIsBrowserBundle(@"com.google.Chrome.app.abc"));
        CHECK(MKVIsBrowserBundle(@"com.apple.Safari"));
        CHECK(!MKVIsBrowserBundle(@"com.apple.Notes") && !MKVIsBrowserBundle(nil));

        CHECK(MKVIsGoogleEditor(@"Don xin - Google Docs - Google Chrome", @"AXTextArea"));
        CHECK(MKVIsGoogleEditor(@"Đơn xin.docx - Google Tài liệu - Google Chrome – Nghĩa", nil));
        CHECK(MKVIsGoogleEditor([@"a - Google Tài liệu" decomposedStringWithCanonicalMapping], @"AXWebArea"));
        CHECK(MKVIsGoogleEditor(@"Bai - Google Slides", @"AXGroup"));
        CHECK(!MKVIsGoogleEditor(@"Don xin - Google Docs - Google Chrome", @"AXTextField"));  // thanh dia chi
        CHECK(!MKVIsGoogleEditor(@"Bang - Google Sheets - Google Chrome", @"AXTextArea"));
        CHECK(!MKVIsGoogleEditor(@"Google Docs là gì? - Google Search", @"AXTextArea"));
        CHECK(!MKVIsGoogleEditor(nil, nil));

        printf("Nhan dien Google Docs: %d ca dat, %d ca loi\n", passed, failed);
    }
    return failed ? 1 : 0;
}
