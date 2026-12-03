//
//  MKVSettingsBridge.m
//  MacKeyViet
//

#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>
#import <Carbon/Carbon.h>
#import "MKVSettingsBridge.h"
#import "AppDelegate.h"
#import "OpenKeyManager.h"

extern AppDelegate* appDelegate;
extern ViewController* viewController;
extern void OnSpellCheckingChanged(void);

extern int vSwitchKeyStatus;
extern int vFreeMark, vCheckSpelling, vUseModernOrthography, vRestoreIfWrongSpelling, vFixRecommendBrowser;
extern int vUseSmartSwitchKey, vUpperCaseFirstChar, vTempOffSpelling, vAllowConsonantZFWJ, vRememberCode;
extern int vOtherLanguage, vTempOffOpenKey, vSendKeyStepByStep, vFixChromiumBrowser, vPerformLayoutCompat;
extern int vUseMacro, vUseMacroInEnglishMode, vAutoCapsMacro, vQuickTelex, vQuickStartConsonant, vQuickEndConsonant;
extern int vShowIconOnDock;

static int* MKVVariableForKey(NSString* key) {
    static NSDictionary<NSString*, NSValue*>* map;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        map = @{
            @"UseMacro": [NSValue valueWithPointer:&vUseMacro],
            @"UseMacroInEnglishMode": [NSValue valueWithPointer:&vUseMacroInEnglishMode],
            @"vAutoCapsMacro": [NSValue valueWithPointer:&vAutoCapsMacro],
            @"QuickTelex": [NSValue valueWithPointer:&vQuickTelex],
            @"vQuickStartConsonant": [NSValue valueWithPointer:&vQuickStartConsonant],
            @"vQuickEndConsonant": [NSValue valueWithPointer:&vQuickEndConsonant],
            @"FreeMark": [NSValue valueWithPointer:&vFreeMark],
            @"Spelling": [NSValue valueWithPointer:&vCheckSpelling],
            @"ModernOrthography": [NSValue valueWithPointer:&vUseModernOrthography],
            @"RestoreIfInvalidWord": [NSValue valueWithPointer:&vRestoreIfWrongSpelling],
            @"FixRecommendBrowser": [NSValue valueWithPointer:&vFixRecommendBrowser],
            @"UseSmartSwitchKey": [NSValue valueWithPointer:&vUseSmartSwitchKey],
            @"UpperCaseFirstChar": [NSValue valueWithPointer:&vUpperCaseFirstChar],
            @"vTempOffSpelling": [NSValue valueWithPointer:&vTempOffSpelling],
            @"vAllowConsonantZFWJ": [NSValue valueWithPointer:&vAllowConsonantZFWJ],
            @"vRememberCode": [NSValue valueWithPointer:&vRememberCode],
            @"vOtherLanguage": [NSValue valueWithPointer:&vOtherLanguage],
            @"vTempOffOpenKey": [NSValue valueWithPointer:&vTempOffOpenKey],
            @"SendKeyStepByStep": [NSValue valueWithPointer:&vSendKeyStepByStep],
            @"vFixChromiumBrowser": [NSValue valueWithPointer:&vFixChromiumBrowser],
            @"vPerformLayoutCompat": [NSValue valueWithPointer:&vPerformLayoutCompat],
        };
    });
    return (int*)map[key].pointerValue;
}

static void MKVSaveSwitchKey(void) {
    [[NSUserDefaults standardUserDefaults] setInteger:vSwitchKeyStatus forKey:@"SwitchKeyStatus"];
    [viewController fillData];
}

@implementation MKVSettingsBridge

+ (BOOL)boolForKey:(NSString*)key {
    return [[NSUserDefaults standardUserDefaults] integerForKey:key] != 0;
}

+ (void)setBool:(BOOL)value forKey:(NSString*)key {
    int* variable = MKVVariableForKey(key);
    NSAssert(variable != NULL, @"Khoa cai dat khong ro: %@", key);
    if (variable == NULL) return;
    [[NSUserDefaults standardUserDefaults] setInteger:value ? 1 : 0 forKey:key];
    *variable = value ? 1 : 0;
    if ([key isEqualToString:@"Spelling"]) OnSpellCheckingChanged();
    [viewController fillData];
}

+ (BOOL)vietnamese {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"InputMethod"] == 1;
}
+ (void)setVietnamese:(BOOL)value {
    if (value != self.vietnamese) [appDelegate onInputMethodSelected];
}

+ (NSInteger)inputType {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"InputType"];
}
+ (void)setInputType:(NSInteger)value {
    if (value != self.inputType) [appDelegate onInputTypeSelectedIndex:(int)value];
}

+ (NSInteger)codeTable {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"CodeTable"];
}
+ (void)setCodeTable:(NSInteger)value {
    if (value != self.codeTable) [appDelegate onCodeTableChanged:(int)value];
}

+ (NSArray<NSString*>*)codeTableNames {
    return [OpenKeyManager getTableCodes];
}

+ (BOOL)switchKeyHasFlag:(NSInteger)flag {
    return (vSwitchKeyStatus & (int)flag) != 0;
}
+ (void)setSwitchKeyFlag:(NSInteger)flag on:(BOOL)on {
    if (on) vSwitchKeyStatus |= (int)flag;
    else vSwitchKeyStatus &= ~(int)flag;
    MKVSaveSwitchKey();
}

+ (NSString*)switchKeyName {
    unsigned int character = ((unsigned int)vSwitchKeyStatus >> 24) & 0xFF;
    if (character == 0xFE) return @"";
    if (character == kVK_Space) return @"Space";
    return [[NSString stringWithFormat:@"%c", (char)character] uppercaseString] ?: @"?";
}

// Byte thap: ma phim; byte cao: ky tu hien thi (0xFE: khong dung phim ky tu).
+ (void)setSwitchKeyCode:(unsigned short)keyCode character:(unsigned short)character {
    unsigned int status = (unsigned int)vSwitchKeyStatus & 0x00FFFF00;
    status |= (keyCode & 0xFF) | ((unsigned int)(character & 0xFF) << 24);
    vSwitchKeyStatus = (int)status;
    MKVSaveSwitchKey();
}
+ (void)clearSwitchKey {
    [self setSwitchKeyCode:0xFE character:0xFE];
}

+ (BOOL)engineHealthy { return [OpenKeyManager isTapHealthy]; }
+ (BOOL)accessibilityGranted { return AXIsProcessTrusted(); }
+ (NSString*)secureInputApp { return [appDelegate secureInputAppName]; }
+ (NSString*)secureInputAdviceFor:(NSString*)app { return [appDelegate secureInputAdviceFor:app]; }
+ (void)restartEngine { [appDelegate onRestartEngine]; }

static void MKVStoreBool(NSString* key, BOOL value) {
    [[NSUserDefaults standardUserDefaults] setInteger:value ? 1 : 0 forKey:key];
}

+ (BOOL)runOnStartup { return [self boolForKey:@"RunOnStartup"]; }
+ (void)setRunOnStartup:(BOOL)value {
    MKVStoreBool(@"RunOnStartup", value);
    [appDelegate setRunOnStartup:value];
}
+ (BOOL)showWindowOnStartup { return [self boolForKey:@"ShowUIOnStartup"]; }
+ (void)setShowWindowOnStartup:(BOOL)value { MKVStoreBool(@"ShowUIOnStartup", value); }
+ (BOOL)grayIcon { return [self boolForKey:@"GrayIcon"]; }
+ (void)setGrayIcon:(BOOL)value {
    MKVStoreBool(@"GrayIcon", value);
    [appDelegate setGrayIcon:value];
}
+ (BOOL)showDockIcon { return [self boolForKey:@"vShowIconOnDock"]; }
+ (void)setShowDockIcon:(BOOL)value {
    MKVStoreBool(@"vShowIconOnDock", value);
    vShowIconOnDock = value ? 1 : 0;
    [appDelegate showIconOnDock:value];
}
+ (void)openLog { [appDelegate onOpenLog]; }
+ (void)openAccessibilitySettings {
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"]];
}
+ (void)restoreDefaults {
    [appDelegate loadDefaultConfig];
    [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"ShowUIOnStartup"];
    [[NSUserDefaults standardUserDefaults] setInteger:1 forKey:@"RunOnStartup"];
    [viewController fillData];
}

+ (NSString*)versionString {
    NSBundle* bundle = [NSBundle mainBundle];
    return [NSString stringWithFormat:@"Phiên bản %@ (%@)",
            [bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"?",
            [bundle objectForInfoDictionaryKey:@"CFBundleVersion"] ?: @"?"];
}

@end
