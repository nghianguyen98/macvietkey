// Test cho engine go Telex/VNI cua MacKeyViet.
// Gia lap ban phim: dua tung phim vao vKeyHandleEvent() roi ap ket qua len mot "man hinh"
// giong cach OpenKey.mm lam. Moi ca chay trong tien trinh con rieng de engine khong
// mang trang thai tu ca truoc sang.
// Trong chuoi phim: '<' = Backspace, '\n' = Return.

#include <cstdio>
#include <map>
#include <string>
#include <sys/wait.h>
#include <unistd.h>
#include "Engine.h"

// Bien cau hinh ma ung dung phai dinh nghia (xem Engine.h)
int vLanguage = 1, vInputType = vTelex, vFreeMark = 0, vCodeTable = 0, vSwitchKeyStatus = 0;
int vCheckSpelling = 1, vUseModernOrthography = 0, vQuickTelex = 0, vRestoreIfWrongSpelling = 0;
int vFixRecommendBrowser = 0, vUseMacro = 0, vUseMacroInEnglishMode = 0, vAutoCapsMacro = 0;
int vSendKeyStepByStep = 0, vUseSmartSwitchKey = 0, vUpperCaseFirstChar = 0, vTempOffSpelling = 0;
int vAllowConsonantZFWJ = 0, vQuickStartConsonant = 0, vQuickEndConsonant = 0, vRememberCode = 0;
int vOtherLanguage = 0, vTempOffOpenKey = 0;

extern Uint16 keyCodeToCharacter(const Uint32& keyCode);

struct Key { Uint16 code; bool shift; };

static Key toKey(char c) {
    static const std::map<char, Uint16> base = {
        {'a',KEY_A},{'b',KEY_B},{'c',KEY_C},{'d',KEY_D},{'e',KEY_E},{'f',KEY_F},{'g',KEY_G},{'h',KEY_H},
        {'i',KEY_I},{'j',KEY_J},{'k',KEY_K},{'l',KEY_L},{'m',KEY_M},{'n',KEY_N},{'o',KEY_O},{'p',KEY_P},
        {'q',KEY_Q},{'r',KEY_R},{'s',KEY_S},{'t',KEY_T},{'u',KEY_U},{'v',KEY_V},{'w',KEY_W},{'x',KEY_X},
        {'y',KEY_Y},{'z',KEY_Z},{'0',KEY_0},{'1',KEY_1},{'2',KEY_2},{'3',KEY_3},{'4',KEY_4},{'5',KEY_5},
        {'6',KEY_6},{'7',KEY_7},{'8',KEY_8},{'9',KEY_9},{' ',KEY_SPACE},{'<',KEY_DELETE},{'\n',KEY_RETURN},
        {'.',KEY_DOT},{',',KEY_COMMA},{'[',KEY_LEFT_BRACKET},{']',KEY_RIGHT_BRACKET},{'-',KEY_MINUS},
        {';',KEY_SEMICOLON},{'/',KEY_SLASH}};
    if (c >= 'A' && c <= 'Z') return {base.at((char)(c - 'A' + 'a')), true};
    return {base.at(c), false};
}

static char16_t toChar(Uint32 data) {
    if (data & (PURE_CHARACTER_MASK | CHAR_CODE_MASK)) return (char16_t)(data & CHAR_MASK);
    return (char16_t)keyCodeToCharacter(data);
}

static std::u16string type(const std::string& keys) {
    vKeyHookState* st = (vKeyHookState*)vKeyInit();
    std::u16string screen;
    auto erase = [&](size_t n) { screen.erase(screen.size() - std::min(n, screen.size())); };
    for (char c : keys) {
        Key k = toKey(c);
        vKeyHandleEvent(vKeyEvent::Keyboard, vKeyEventState::KeyDown, k.code, k.shift ? 1 : 0, false);
        auto passThrough = [&] {
            if (c == '<') erase(1);
            else screen.push_back((char16_t)c);
        };
        if (st->code == vDoNothing) {
            passThrough();
        } else if (st->code == vWillProcess || st->code == vRestore || st->code == vRestoreAndStartNewSession) {
            if (st->backspaceCount < MAX_BUFF) erase(st->backspaceCount);
            for (int i = st->newCharCount - 1; i >= 0; i--) screen.push_back(toChar(st->charData[i]));
            if (st->code != vWillProcess) passThrough();
            if (st->code == vRestoreAndStartNewSession) startNewSession();
        } else if (st->code == vReplaceMaro) {
            erase(st->backspaceCount);
            for (Uint32 d : st->macroData) screen.push_back(toChar(d));
            passThrough();
        }
    }
    return screen;
}

static std::string utf8(const std::u16string& s) {
    std::string out;
    for (char16_t c : s) {
        if (c < 0x80) out += (char)c;
        else if (c < 0x800) { out += (char)(0xC0 | (c >> 6)); out += (char)(0x80 | (c & 0x3F)); }
        else { out += (char)(0xE0 | (c >> 12)); out += (char)(0x80 | ((c >> 6) & 0x3F)); out += (char)(0x80 | (c & 0x3F)); }
    }
    return out;
}

static int passed = 0, failed = 0;

static void check(const char* group, const std::string& keys, const std::string& expected) {
    fflush(stdout);
    pid_t pid = fork();
    if (pid == 0) {
        std::string got = utf8(type(keys));
        if (got == expected) _exit(0);
        printf("FAIL [%s] go \"%s\": mong doi \"%s\", nhan \"%s\"\n", group, keys.c_str(), expected.c_str(), got.c_str());
        fflush(stdout);
        _exit(1);
    }
    int status = 0;
    waitpid(pid, &status, 0);
    if (WIFEXITED(status) && WEXITSTATUS(status) == 0) passed++;
    else {
        failed++;
        if (!WIFEXITED(status)) printf("CRASH [%s] go \"%s\" (signal %d)\n", group, keys.c_str(), WTERMSIG(status));
    }
}

int main() {
    vInputType = vTelex;
    // 5 dau thanh va xoa dau
    check("telex dau", "as", "á");
    check("telex dau", "af", "à");
    check("telex dau", "ar", "ả");
    check("telex dau", "ax", "ã");
    check("telex dau", "aj", "ạ");
    check("telex dau", "asz", "a");
    check("telex dau", "asf", "à");
    // Chu co mu / moc / gach
    check("telex chu", "aa", "â");
    check("telex chu", "aw", "ă");
    check("telex chu", "ee", "ê");
    check("telex chu", "oo", "ô");
    check("telex chu", "ow", "ơ");
    check("telex chu", "uw", "ư");
    check("telex chu", "w", "ư");
    check("telex chu", "dd", "đ");
    check("telex chu", "[", "ơ");
    check("telex chu", "]", "ư");
    check("telex chu", "Ww", "W"); // huy "ư": giu kieu chu cua phim dau
    check("telex chu", "tw", "tư");
    check("telex chu", "nhw", "như");
    check("telex chu", "ww ", "w ");
    // Tu va cau
    check("telex tu", "tieengs", "tiếng");
    check("telex tu", "Vieetj", "Việt");
    check("telex tu", "VIEETJ", "VIỆT");
    check("telex tu", "dduwowcj", "được");
    check("telex tu", "dduowcj", "được");
    check("telex tu", "nguwowif", "người");
    check("telex tu", "truowngf", "trường");
    check("telex tu", "thuowr", "thuở");
    check("telex tu", "quas", "quá");
    check("telex tu", "quyeenf", "quyền");
    check("telex tu", "giuwx", "giữ");
    check("telex tu", "gif", "gì");
    check("telex tu", "ginf", "gìn");
    check("telex tu", "nghieeng", "nghiêng");
    check("telex tu", "khuyur", "khuỷu" );
    check("telex tu", "hoangf", "hoàng");
    check("telex tu", "muaf", "mùa");
    check("telex tu", "cuar", "của");
    check("telex tu", "toans", "toán");
    check("telex tu", "xoong", "xông");
    check("telex tu", "ddaats nuwowcs", "đất nước");
    check("telex tu", "xin chaof, banj.", "xin chào, bạn.");
    check("telex tu", "mootj\nhai", "một\nhai");
    // Go dau o cuoi tu, mu o cuoi tu
    check("telex vi tri", "tieesng", "tiếng");
    check("telex vi tri", "tienge", "tiêng");
    check("telex vi tri", "dangd", "đang");
    // Go lap phim de huy
    check("telex huy", "ass", "as");
    check("telex huy", "aaa", "aa");
    check("telex huy", "ddd", "dd");
    check("telex huy", "aww", "aw");
    // Backspace
    check("telex xoa", "tieengs<", "tiến");
    check("telex xoa", "as<", "");
    check("telex xoa", "vieetj <s", "viết");
    check("telex xoa", "hoaf<", "hò");
    // Quy tac dat dau cu / moi
    check("dau kieu cu", "hoaf", "hòa");
    check("dau kieu cu", "thuyr", "thủy");
    vUseModernOrthography = 1;
    check("dau kieu moi", "hoaf", "hoà");
    check("dau kieu moi", "thuyr", "thuỷ");
    vUseModernOrthography = 0;
    // Tu tieng Anh khong bi bien doi khi bat kiem tra chinh ta
    check("chinh ta", "class", "class");
    check("chinh ta", "black", "black");
    vRestoreIfWrongSpelling = 1;
    check("khoi phuc", "windows ", "windows ");
    check("khoi phuc", "tieengs ", "tiếng ");
    vRestoreIfWrongSpelling = 0;
    // Quick Telex
    vQuickTelex = 1;
    check("quick telex", "cca", "cha");
    check("quick telex", "nna", "nga");
    vQuickTelex = 0;

    // ===== VNI =====
    vInputType = vVNI;
    check("vni dau", "a1", "á");
    check("vni dau", "a2", "à");
    check("vni dau", "a3", "ả");
    check("vni dau", "a4", "ã");
    check("vni dau", "a5", "ạ");
    check("vni dau", "a10", "a");
    check("vni chu", "a6", "â");
    check("vni chu", "e6", "ê");
    check("vni chu", "o6", "ô");
    check("vni chu", "o7", "ơ");
    check("vni chu", "u7", "ư");
    check("vni chu", "a8", "ă");
    check("vni chu", "d9", "đ");
    check("vni tu", "tie6ng1", "tiếng");
    check("vni tu", "Vie65t", "Việt");
    check("vni tu", "d9u7o7c5", "được");
    check("vni tu", "du7o7c59", "được"); // go dau gach d o cuoi tu
    check("vni tu", "ngu7o7i2", "người");
    check("vni tu", "tru7o7ng2", "trường");
    check("vni tu", "quye6n2", "quyền");
    check("vni tu", "d9a6t1 nu7o7c1", "đất nước");
    check("vni huy", "a11", "a1");
    check("vni so", "2026", "2026");
    check("vni xoa", "tie6ng1<", "tiến");

    printf("%d ca dat, %d ca loi\n", passed, failed);
    return failed ? 1 : 0;
}
