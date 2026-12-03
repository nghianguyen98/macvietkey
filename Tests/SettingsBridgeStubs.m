// Stub cho AppDelegate, engine... de bien dich rieng MKVSettingsBridge.m (test va dung anh xem truoc).
#import <Cocoa/Cocoa.h>
#import "AppDelegate.h"
#import "OpenKeyManager.h"

int vSwitchKeyStatus = 0x7A000206;
int vFreeMark, vCheckSpelling = 1, vUseModernOrthography, vRestoreIfWrongSpelling, vFixRecommendBrowser = 1;
int vUseSmartSwitchKey = 1, vUpperCaseFirstChar, vTempOffSpelling, vAllowConsonantZFWJ, vRememberCode = 1;
int vOtherLanguage = 1, vTempOffOpenKey, vSendKeyStepByStep, vFixChromiumBrowser, vPerformLayoutCompat;
int vUseMacro, vUseMacroInEnglishMode, vAutoCapsMacro, vQuickTelex, vQuickStartConsonant, vQuickEndConsonant;
int vShowIconOnDock;
int stubSpellingChanged = 0, stubRunOnStartup = -1, stubDockIcon = -1;
ViewController* viewController = nil;

void OnSpellCheckingChanged(void) { stubSpellingChanged++; }

@interface StubDelegate : NSObject
@end
@implementation StubDelegate
- (void)onInputMethodSelected {
    NSUserDefaults* d = [NSUserDefaults standardUserDefaults];
    [d setInteger:[d integerForKey:@"InputMethod"] == 1 ? 0 : 1 forKey:@"InputMethod"];
}
- (void)onInputTypeSelectedIndex:(int)i { [[NSUserDefaults standardUserDefaults] setInteger:i forKey:@"InputType"]; }
- (void)onCodeTableChanged:(int)i { [[NSUserDefaults standardUserDefaults] setInteger:i forKey:@"CodeTable"]; }
- (NSString*)secureInputAppName { return nil; }
- (void)setRunOnStartup:(BOOL)v { stubRunOnStartup = v; }
- (void)setGrayIcon:(BOOL)v {}
- (void)showIconOnDock:(BOOL)v { stubDockIcon = v; }
- (void)onOpenLog {}
- (void)setQuickConvertString {}
- (NSString*)secureInputAdviceFor:(NSString*)a { return @""; }
@end
AppDelegate* appDelegate;
__attribute__((constructor)) static void stubInit(void) { appDelegate = (AppDelegate*)[StubDelegate new]; }

@implementation OpenKeyManager
+ (NSArray*)getTableCodes { return @[@"Unicode", @"TCVN3 (ABC)", @"VNI Windows", @"Unicode tổ hợp", @"Vietnamese Locale CP 1258"]; }
+ (BOOL)isTapHealthy { return YES; }
@end
