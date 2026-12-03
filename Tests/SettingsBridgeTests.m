// Test cho MKVSettingsBridge.m
#import <Foundation/Foundation.h>
#import "MKVSettingsBridge.h"
extern int vSwitchKeyStatus, vCheckSpelling, vFixChromiumBrowser, stubSpellingChanged;
extern int vUseMacro, vQuickEndConsonant, vShowIconOnDock, stubRunOnStartup, stubDockIcon;

static int passed = 0, failed = 0;
#define CHECK(x) do { if (x) passed++; else { failed++; printf("LOI dong %d: %s\n", __LINE__, #x); } } while (0)

int main(void) {
    @autoreleasepool {
        NSUserDefaults* d = [NSUserDefaults standardUserDefaults];
        [MKVSettingsBridge setBool:NO forKey:@"Spelling"];
        CHECK(vCheckSpelling == 0 && [d integerForKey:@"Spelling"] == 0 && stubSpellingChanged == 1);
        [MKVSettingsBridge setBool:YES forKey:@"vFixChromiumBrowser"];
        CHECK(vFixChromiumBrowser == 1 && [MKVSettingsBridge boolForKey:@"vFixChromiumBrowser"]);
        CHECK(stubSpellingChanged == 1);

        MKVSettingsBridge.vietnamese = YES;  CHECK(MKVSettingsBridge.vietnamese);
        MKVSettingsBridge.vietnamese = YES;  CHECK(MKVSettingsBridge.vietnamese);
        MKVSettingsBridge.vietnamese = NO;   CHECK(!MKVSettingsBridge.vietnamese);
        MKVSettingsBridge.inputType = 1;     CHECK(MKVSettingsBridge.inputType == 1);
        MKVSettingsBridge.codeTable = 3;     CHECK(MKVSettingsBridge.codeTable == 3);

        vSwitchKeyStatus = 0x7A000206;   // Option + Z
        CHECK([MKVSettingsBridge switchKeyHasFlag:0x200] && ![MKVSettingsBridge switchKeyHasFlag:0x100]);
        CHECK([MKVSettingsBridge.switchKeyName isEqualToString:@"Z"]);
        [MKVSettingsBridge setSwitchKeyFlag:0x8000 on:YES];
        CHECK(vSwitchKeyStatus == 0x7A008206 && [d integerForKey:@"SwitchKeyStatus"] == 0x7A008206);
        [MKVSettingsBridge clearSwitchKey];
        CHECK((unsigned)vSwitchKeyStatus == 0xFE0082FEu && MKVSettingsBridge.switchKeyName.length == 0);
        CHECK([d integerForKey:@"SwitchKeyStatus"] == vSwitchKeyStatus);
        [MKVSettingsBridge setSwitchKeyCode:49 character:49];
        CHECK((unsigned)vSwitchKeyStatus == 0x31008231u && [MKVSettingsBridge.switchKeyName isEqualToString:@"Space"]);
        [MKVSettingsBridge setSwitchKeyFlag:0x200 on:NO];
        CHECK((unsigned)vSwitchKeyStatus == 0x31008031u);

        [MKVSettingsBridge setBool:YES forKey:@"UseMacro"];
        [MKVSettingsBridge setBool:YES forKey:@"vQuickEndConsonant"];
        CHECK(vUseMacro == 1 && vQuickEndConsonant == 1);
        MKVSettingsBridge.runOnStartup = NO;  CHECK(stubRunOnStartup == 0 && !MKVSettingsBridge.runOnStartup);
        MKVSettingsBridge.showDockIcon = YES; CHECK(stubDockIcon == 1 && vShowIconOnDock == 1);
        MKVSettingsBridge.grayIcon = YES;     CHECK([d integerForKey:@"GrayIcon"] == 1);
        MKVSettingsBridge.showWindowOnStartup = YES; CHECK([d integerForKey:@"ShowUIOnStartup"] == 1);

        [d removePersistentDomainForName:[[NSProcessInfo processInfo] processName]];
        printf("Cau noi cai dat: %d ca dat, %d ca loi\n", passed, failed);
    }
    return failed ? 1 : 0;
}
