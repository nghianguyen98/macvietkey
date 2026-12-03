// Test cho MKVSecureInputPolicy.h
#include <stdio.h>
#include "MKVSecureInputPolicy.h"

static int failed = 0, passed = 0;
static void check(const char* name, MKVSecureAction got, MKVSecureAction want) {
    if (got == want) passed++;
    else { failed++; printf("LOI %s: duoc %d, mong %d\n", name, got, want); }
}

int main(void) {
    MKVSecureState s = {0};
    check("binh thuong", MKVSecureStep(&s, false, false, 0), MKVSecureNothing);
    check("vua bat", MKVSecureStep(&s, true, false, 10), MKVSecureNothing);
    check("go mat khau ngan", MKVSecureStep(&s, true, false, 12), MKVSecureNothing);
    check("tat truoc han: khong can xoa", MKVSecureStep(&s, false, false, 13), MKVSecureNothing);
    check("bat lai: dem tu dau", MKVSecureStep(&s, true, false, 100), MKVSecureNothing);
    check("chua du 4 giay", MKVSecureStep(&s, true, false, 103.9), MKVSecureNothing);
    check("doi bieu tuong", MKVSecureStep(&s, true, false, 104), MKVSecureShowWarning);
    check("chua thong bao", MKVSecureStep(&s, true, false, 110), MKVSecureNothing);
    check("thong bao", MKVSecureStep(&s, true, false, 120), MKVSecureNotify);
    check("chi thong bao mot lan", MKVSecureStep(&s, true, false, 500), MKVSecureNothing);
    check("het khoa", MKVSecureStep(&s, false, false, 501), MKVSecureClear);
    check("khoa man hinh khong canh bao", MKVSecureStep(&s, true, true, 600), MKVSecureNothing);
    check("van khoa man hinh", MKVSecureStep(&s, true, true, 700), MKVSecureNothing);
    check("mo khoa ma van bi: dem tu dau", MKVSecureStep(&s, true, false, 701), MKVSecureNothing);
    check("canh bao sau mo khoa", MKVSecureStep(&s, true, false, 705), MKVSecureShowWarning);
    check("khoa man hinh thi xoa", MKVSecureStep(&s, true, true, 706), MKVSecureClear);
    printf("Secure Input: %d ca dat, %d ca loi\n", passed, failed);
    return failed ? 1 : 0;
}
