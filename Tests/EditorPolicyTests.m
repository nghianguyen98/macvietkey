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

        // Word Online
        CHECK(MKVIsWordOnline(@"Don xin.docx - Google Chrome", nil, nil));
        CHECK(MKVIsWordOnline(@"Document - Word - Google Chrome – Nghĩa", nil, @"AXTextArea"));
        CHECK(MKVIsWordOnline(@"Tai lieu", @"https://abc.sharepoint.com/:w:/r/sites/x", nil));
        CHECK(MKVIsWordOnline(@"Tai lieu", @"https://word.cloud.microsoft/open/onedrive/", nil));
        CHECK(MKVIsWordOnline(@"Tai lieu", @"https://onedrive.live.com/edit.aspx?file=a.docx", @"AXWebArea"));
        CHECK(!MKVIsWordOnline(@"Don xin.docx - Google Docs - Google Chrome", nil, nil));    // da xu ly o nhanh Google Docs
        CHECK(!MKVIsWordOnline(@"Don xin.docx", nil, @"AXTextField"));                        // thanh dia chi
        CHECK(!MKVIsWordOnline(@"Word of the day - Google Chrome", @"https://example.com/word", nil));
        CHECK(!MKVIsWordOnline(@"Trang chu", @"https://abc.sharepoint.com/sites/x", nil));
        CHECK(!MKVIsWordOnline(nil, nil, nil));

        printf("Nhan dien Google Docs va Word Online: %d ca dat, %d ca loi\n", passed, failed);
    }
    return failed ? 1 : 0;
}
