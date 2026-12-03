// Test cho MKVToolsBridge.mm (bang go tat va chuyen ma), dung engine that.
#import <Cocoa/Cocoa.h>
#import "MKVToolsBridge.h"
#import "OpenKeyManager.h"
#import "AppDelegate.h"
#include "Engine.h"
#include "ConvertTool.h"

int vLanguage = 1, vInputType = 0, vFreeMark = 0, vCodeTable = 0, vSwitchKeyStatus = 0;
int vCheckSpelling = 1, vUseModernOrthography = 0, vQuickTelex = 0, vRestoreIfWrongSpelling = 0;
int vFixRecommendBrowser = 0, vUseMacro = 1, vUseMacroInEnglishMode = 0, vAutoCapsMacro = 0;
int vSendKeyStepByStep = 0, vUseSmartSwitchKey = 0, vUpperCaseFirstChar = 0, vTempOffSpelling = 0;
int vAllowConsonantZFWJ = 0, vQuickStartConsonant = 0, vQuickEndConsonant = 0, vRememberCode = 0;
int vOtherLanguage = 0, vTempOffOpenKey = 0;
AppDelegate* appDelegate = nil;

@implementation OpenKeyManager
+ (BOOL)isInited { return NO; }
+ (BOOL)quickConvert { return NO; }
@end

static int passed = 0, failed = 0;
#define CHECK(x) do { if (x) passed++; else { failed++; printf("LOI dong %d: %s\n", __LINE__, #x); } } while (0)

static MKVMacro* find(NSString* name) {
    for (MKVMacro* m in [MKVToolsBridge macros]) if ([m.name isEqualToString:name]) return m;
    return nil;
}

int main(void) {
    @autoreleasepool {
        NSUserDefaults* d = [NSUserDefaults standardUserDefaults];
        [d removePersistentDomainForName:[[NSProcessInfo processInfo] processName]];

        CHECK([MKVToolsBridge macros].count == 0);
        CHECK(![MKVToolsBridge saveMacro:@"" content:@"x"]);
        CHECK([MKVToolsBridge saveMacro:@"vn" content:@"Việt Nam"]);
        CHECK([MKVToolsBridge saveMacro:@"hn" content:@"Hà Nội"]);
        CHECK([MKVToolsBridge hasMacro:@"vn"] && [find(@"vn").content isEqualToString:@"Việt Nam"]);
        CHECK([MKVToolsBridge saveMacro:@"vn" content:@"Việt Nam: a:b"]);
        CHECK([MKVToolsBridge macros].count == 2 && [find(@"vn").content isEqualToString:@"Việt Nam: a:b"]);
        CHECK([[d objectForKey:@"macroData"] length] > 0);

        NSString* path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"mkv_macro_test.txt"];
        [MKVToolsBridge exportMacrosToPath:path];
        CHECK([MKVToolsBridge deleteMacro:@"vn"] && ![MKVToolsBridge deleteMacro:@"vn"]);
        CHECK([MKVToolsBridge saveMacro:@"sg" content:@"Sài Gòn"]);
        [MKVToolsBridge importMacrosFromPath:path keepExisting:YES];
        CHECK([MKVToolsBridge macros].count == 3 && [find(@"vn").content isEqualToString:@"Việt Nam: a:b"]);
        [MKVToolsBridge importMacrosFromPath:path keepExisting:NO];
        CHECK([MKVToolsBridge macros].count == 2 && find(@"sg") == nil);
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];

        MKVToolsBridge.fromCode = 2; MKVToolsBridge.toCode = 0;
        [MKVToolsBridge swapCodes];
        CHECK(MKVToolsBridge.fromCode == 0 && MKVToolsBridge.toCode == 2 && [d integerForKey:@"convertToolToCode"] == 2);
        MKVToolsBridge.letterCase = 3; CHECK(convertToolToCapsFirstLetter && !convertToolToAllCaps && MKVToolsBridge.letterCase == 3);
        MKVToolsBridge.letterCase = 1; CHECK(convertToolToAllCaps && !convertToolToCapsFirstLetter);
        MKVToolsBridge.toCode = 0;
        CHECK(convertUtil("tiếng việt") == "TIẾNG VIỆT");
        MKVToolsBridge.letterCase = 0; MKVToolsBridge.removeMarks = YES;
        CHECK(convertUtil("tiếng việt") == "tieng viet");
        MKVToolsBridge.alertWhenDone = NO;
        CHECK(convertToolDontAlertWhenCompleted && [d integerForKey:@"convertToolDontAlertWhenCompleted"] == 0);

        convertToolHotKey = (int)0xFE0000FEu;
        CHECK(MKVToolsBridge.convertHotKeyName.length == 0);
        [MKVToolsBridge setConvertHotKeyFlag:0x100 on:YES];
        [MKVToolsBridge setConvertHotKeyCode:8 character:'c'];
        CHECK((unsigned)convertToolHotKey == 0x63000108u && [MKVToolsBridge.convertHotKeyName isEqualToString:@"C"]);

        [d removePersistentDomainForName:[[NSProcessInfo processInfo] processName]];
        printf("Go tat va chuyen ma: %d ca dat, %d ca loi\n", passed, failed);
    }
    return failed ? 1 : 0;
}
