//
//  AppDelegate.m
//  ModernKey
//
//  Created by Tuyen on 1/18/19.
//  Copyright © 2019 Tuyen Mai. All rights reserved.
//

#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#import <Cocoa/Cocoa.h>
#import <ServiceManagement/ServiceManagement.h>
#include <libproc.h>
#include <sys/proc_info.h>
#import "AppDelegate.h"
#import "ViewController.h"
#import "OpenKeyManager.h"
#import "MJAccessibilityUtils.h"
#import "MKVSecureInputPolicy.h"
#import "MacKeyViet-Swift.h"
#import <UserNotifications/UserNotifications.h>

AppDelegate* appDelegate;
extern ViewController* viewController;
extern void OnTableCodeChange(void);
extern void OnInputMethodChanged(void);
extern void RequestNewSession(void);
extern void OnActiveAppChanged(void);

//see document in Engine.h
int vLanguage = 1;
int vInputType = 0;
int vFreeMark = 0;
int vCodeTable = 0;
int vCheckSpelling = 1;
int vUseModernOrthography = 1;
int vQuickTelex = 0;
#define DEFAULT_SWITCH_STATUS 0x7A000206 //default option + z
int vSwitchKeyStatus = DEFAULT_SWITCH_STATUS;
int vRestoreIfWrongSpelling = 0;
int vFixRecommendBrowser = 1;
int vUseMacro = 1;
int vUseMacroInEnglishMode = 1;
int vAutoCapsMacro = 0;
int vSendKeyStepByStep = 0;
int vUseSmartSwitchKey = 1;
int vUpperCaseFirstChar = 0;
int vTempOffSpelling = 0;
int vAllowConsonantZFWJ = 0;
int vQuickStartConsonant = 0;
int vQuickEndConsonant = 0;
int vRememberCode = 1; //new on version 2.0
int vOtherLanguage = 1; //new on version 2.0
int vTempOffOpenKey = 0; //new on version 2.0

int vShowIconOnDock = 0; //new on version 2.0

int vPerformLayoutCompat = 0;

//beta feature
int vFixChromiumBrowser = 0; //new on version 2.0

extern int convertToolHotKey;
extern bool convertToolDontAlertWhenCompleted;

@interface AppDelegate () <NSMenuDelegate>

@end


#pragma mark - MacKeyViet theme
#define MKV_STATUS_ITEM_NAME @"MacKeyVietStatusItem"
// Mau nhan cua giao dien moi (do Viet)
static NSColor* MKVAccent(void) { return [NSColor colorWithSRGBRed:0xE5/255.0 green:0x33/255.0 blue:0x3F/255.0 alpha:1.0]; }
static NSColor* MKVBackground(void) { return [NSColor colorWithSRGBRed:0x0E/255.0 green:0x0F/255.0 blue:0x13/255.0 alpha:1.0]; }

// Ve bieu tuong "Vi"/"En" tren thanh menu, cung bang mau voi logo.
// "Vi": o do chuyen sac, chu vang. "En": o vien don sac, tu doi mau theo thanh menu.
// asTemplate=YES (tuy chon "Bieu tuong don sac"): "Vi" thanh o dac don sac, chu khoet rong.
static NSImage* MKVBadgeImage(NSString* text, BOOL vietnamese, BOOL asTemplate) {
    BOOL outline = !vietnamese;
    BOOL isTemplate = outline || asTemplate;
    NSColor* textColor = isTemplate ? [NSColor blackColor]
        : [NSColor colorWithSRGBRed:0xFF/255.0 green:0xD6/255.0 blue:0x5A/255.0 alpha:1.0];
    NSFont* font = [NSFont systemFontOfSize:11 weight:NSFontWeightHeavy];
    NSDictionary* attrs = @{NSFontAttributeName: font, NSForegroundColorAttributeName: textColor};
    NSSize textSize = [text sizeWithAttributes:attrs];
    NSSize size = NSMakeSize(MAX(ceil(textSize.width) + 10, 24), 16);
    NSImage* img = [NSImage imageWithSize:size flipped:NO drawingHandler:^BOOL(NSRect dstRect) {
        NSPoint pt = NSMakePoint((dstRect.size.width - textSize.width) / 2.0,
                                 (dstRect.size.height - textSize.height) / 2.0);
        if (outline) {
            NSBezierPath* path = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(dstRect, 0.75, 0.75) xRadius:4 yRadius:4];
            path.lineWidth = 1.5;
            [[NSColor blackColor] setStroke];
            [path stroke];
        } else {
            NSBezierPath* path = [NSBezierPath bezierPathWithRoundedRect:dstRect xRadius:4.5 yRadius:4.5];
            if (asTemplate) {
                [[NSColor blackColor] setFill];
                [path fill];
                // khoet chu ra khoi nen de anh template hien dung tren ca nen sang/toi
                [[NSGraphicsContext currentContext] setCompositingOperation:NSCompositingOperationDestinationOut];
            } else {
                NSGradient* g = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0xE8/255.0 green:0x3C/255.0 blue:0x44/255.0 alpha:1.0]
                                                              endingColor:[NSColor colorWithSRGBRed:0xB0/255.0 green:0x12/255.0 blue:0x21/255.0 alpha:1.0]];
                [g drawInBezierPath:path angle:-90];
            }
        }
        [text drawAtPoint:pt withAttributes:attrs];
        return YES;
    }];
    [img setTemplate:isTemplate];
    return img;
}

// Ap giao dien toi cho cac cua so cua app
static void MKVStyleWindow(NSWindow* w) {
    if (w == nil) return;
    w.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    w.backgroundColor = MKVBackground();
    w.titlebarAppearsTransparent = YES;
}

// Dua app len truoc (API moi tu macOS 14)
static void MKVActivateApp(void) {
    if (@available(macOS 14.0, *)) {
        [NSApp activate];
    } else {
        [NSApp activateIgnoringOtherApps:YES];
    }
}

// Khoi dong lai chinh app (sau khi duoc cap quyen)
static void MKVRelaunch(void) {
    NSString* path = [[NSBundle mainBundle] bundlePath];
    NSString* cmd = [NSString stringWithFormat:@"sleep 1; /usr/bin/open \"%@\"", path];
    NSError* err = nil;
    [NSTask launchedTaskWithExecutableURL:[NSURL fileURLWithPath:@"/bin/sh"]
                                arguments:@[@"-c", cmd]
                                    error:&err
                       terminationHandler:nil];
    [NSApp terminate:nil];
}

// Secure Input: khi mot app (o mat khau, trinh quan ly mat khau, Terminal "Secure Keyboard Entry"...)
// bat che do nay, macOS KHONG gui phim cho bo go nao ca. Day la nguyen nhan pho bien
// khien "tu nhien khong go duoc tieng Viet". Tra ve ten app dang bat, hoac nil.
static NSString* MKVSecureInputAppName(void) {
    if (!IsSecureEventInputEnabled()) return nil;
    NSString* name = nil;
    CFDictionaryRef dictRef = CGSessionCopyCurrentDictionary();
    if (dictRef) {
        NSDictionary* dict = CFBridgingRelease(dictRef);
        NSNumber* pid = dict[@"kCGSSessionSecureInputPID"];
        if (pid != nil) {
            NSRunningApplication* app = [NSRunningApplication runningApplicationWithProcessIdentifier:pid.intValue];
            name = [app.bundleIdentifier isEqualToString:@"com.apple.loginwindow"] ? @"loginwindow" : app.localizedName;
        }
    }
    return name ?: @"Một ứng dụng";
}

// Cach xu ly, tuy theo app dang giu Secure Input.
static NSString* MKVSecureInputAdvice(NSString* appName) {
    if ([appName isEqualToString:@"loginwindow"]) {
        return @"Nhấn ⌃⌘Q để khóa màn hình rồi mở lại bằng mật khẩu. Nếu chưa được, hãy đăng xuất rồi đăng nhập lại.";
    }
    return [NSString stringWithFormat:@"Hãy rời ô mật khẩu, hoặc đóng và mở lại %@.", appName];
}

static BOOL MKVScreenIsLocked(void) {
    CFDictionaryRef dictRef = CGSessionCopyCurrentDictionary();
    if (!dictRef) return NO;
    NSDictionary* dict = CFBridgingRelease(dictRef);
    return [dict[@"CGSSessionScreenIsLocked"] boolValue];
}

#define MKV_SECURE_NOTIFICATION_ID @"MacKeyVietSecureInput"

static void MKVPostSecureNotification(NSString* appName) {
    UNUserNotificationCenter* center = [UNUserNotificationCenter currentNotificationCenter];
    [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert
                          completionHandler:^(BOOL granted, NSError* error) {
        if (!granted) {
            MKVLog(@"Khong duoc phep gui thong bao: %@", error.localizedDescription ?: @"nguoi dung chua cho phep");
            return;
        }
        UNMutableNotificationContent* content = [[UNMutableNotificationContent alloc] init];
        content.title = [NSString stringWithFormat:@"%@ đang khóa bàn phím", appName];
        content.body = [@"Chưa gõ được tiếng Việt. " stringByAppendingString:MKVSecureInputAdvice(appName)];
        [center addNotificationRequest:[UNNotificationRequest requestWithIdentifier:MKV_SECURE_NOTIFICATION_ID content:content trigger:nil]
                 withCompletionHandler:nil];
    }];
}

// O mau cam "⚠︎" thay cho Vi/En khi ban phim bi khoa.
static NSImage* MKVWarningImage(void) {
    NSDictionary* attrs = @{NSFontAttributeName: [NSFont systemFontOfSize:11 weight:NSFontWeightHeavy],
                            NSForegroundColorAttributeName: [NSColor blackColor]};
    NSString* text = @"⚠\uFE0E";
    NSSize textSize = [text sizeWithAttributes:attrs];
    return [NSImage imageWithSize:NSMakeSize(24, 16) flipped:NO drawingHandler:^BOOL(NSRect r) {
        [[NSColor systemOrangeColor] setFill];
        [[NSBezierPath bezierPathWithRoundedRect:r xRadius:4.5 yRadius:4.5] fill];
        [text drawAtPoint:NSMakePoint((r.size.width - textSize.width) / 2.0, (r.size.height - textSize.height) / 2.0)
           withAttributes:attrs];
        return YES;
    }];
}

static NSImage* MKVSymbol(NSString* name) {
    NSImage* img = [NSImage imageWithSystemSymbolName:name accessibilityDescription:nil];
    return img;
}

@implementation AppDelegate {
    NSWindowController *_mainWC;
    NSWindowController *_macroWC;
    NSWindowController *_convertWC;
    NSWindowController *_aboutWC;
    
    NSStatusItem *statusItem;
    NSTimer *_secureTimer;
    MKVSecureState _secureState;
    NSMenu *theMenu;
    
    NSMenuItem* menuInputMethod;
    
    NSMenuItem* mnuTelex;
    NSMenuItem* mnuVNI;
    NSMenuItem* mnuSimpleTelex1;
    NSMenuItem* mnuSimpleTelex2;
    
    NSMenuItem* mnuUnicode;
    NSMenuItem* mnuTCVN;
    NSMenuItem* mnuVNIWindows;
    
    NSMenuItem* mnuUnicodeComposite;
    NSMenuItem* mnuVietnameseLocaleCP1258;
    
    NSMenuItem* mnuQuickConvert;
    NSMenuItem* mnuStatusLine;
}

-(void)askPermission {
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:@"MacKeyViet cần quyền Trợ năng để gõ tiếng Việt"];
    [alert setInformativeText:@"Bấm \"Mở Cài đặt\", rồi bật MacKeyViet trong danh sách Trợ năng.\n\nMacKeyViet sẽ tự khởi động lại ngay khi bạn cấp quyền xong, không cần làm gì thêm.\n\nNếu MacKeyViet đã có trong danh sách mà vẫn không chạy (thường gặp sau khi build lại app): bấm dấu − để xóa nó rồi thêm lại."];
    [alert addButtonWithTitle:@"Mở Cài đặt"];
    [alert addButtonWithTitle:@"Thoát"];
    [alert.window setLevel:NSStatusWindowLevel];
    MKVActivateApp();
    
    NSModalResponse res = [alert runModal];
    if (res != NSAlertFirstButtonReturn) {
        [NSApp terminate:0];
        return;
    }
    MJAccessibilityOpenPanel(); // them app vao danh sach Tro nang
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"]];
    
    // Cho nguoi dung cap quyen, roi tu khoi dong lai app
    [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer * _Nonnull timer) {
        if (AXIsProcessTrusted()) {
            [timer invalidate];
            MKVLog(@"Da duoc cap quyen Tro nang, khoi dong lai app.");
            MKVRelaunch();
        }
    }];
}

- (void)applicationDidFinishLaunching:(NSNotification *)aNotification {
    appDelegate = self;
    
    [self registerSupportedNotification];
    
    //set quick tooltip
    [[NSUserDefaults standardUserDefaults] setObject: [NSNumber numberWithInt: 50]
                                              forKey: @"NSInitialToolTipDelay"];
    
    //check whether this app has been launched before that or not
    //Only check instances owned by current user (for multi-user/Fast User Switching support)
    uid_t currentUID = getuid();
    NSArray<NSRunningApplication *>* runningApps = [[NSWorkspace sharedWorkspace] runningApplications];
    pid_t myPID = [[NSProcessInfo processInfo] processIdentifier];
    BOOL alreadyRunning = NO;

    for (NSRunningApplication *app in runningApps) {
        if ([app.bundleIdentifier isEqualToString:OPENKEY_BUNDLE] &&
            app.processIdentifier != myPID) {
            pid_t pid = app.processIdentifier;
            struct proc_bsdinfo proc;
            int size = proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &proc, sizeof(proc));
            if (size == sizeof(proc) && proc.pbi_uid == currentUID) {
                alreadyRunning = YES;
                break;
            }
        }
    }

    if (alreadyRunning) {
        [NSApp terminate:nil];
        return;
    }
    
    // check if user granted Accessabilty permission
    if (!MJAccessibilityIsEnabled()) {
        [self askPermission];
        return;
    }
    
    vShowIconOnDock = (int)[[NSUserDefaults standardUserDefaults] integerForKey:@"vShowIconOnDock"];
    if (vShowIconOnDock)
        [NSApp setActivationPolicy: NSApplicationActivationPolicyRegular];
    
    if (vSwitchKeyStatus & 0x8000)
        NSBeep();

    [self createStatusBarMenu];
    
    //init
    dispatch_async(dispatch_get_main_queue(), ^{
        if (![OpenKeyManager initEventTap]) {
            [self onControlPanelSelected];
        } else {
            NSInteger showui = [[NSUserDefaults standardUserDefaults] integerForKey:@"ShowUIOnStartup"];
            if (showui == 1) {
                [self onControlPanelSelected];
            }
        }
        [self setQuickConvertString];
    });
    
    //load default config if is first launch
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"NonFirstTime"] == 0) {
        [self loadDefaultConfig];
    }
    [[NSUserDefaults standardUserDefaults] setInteger:1 forKey:@"NonFirstTime"];
    
    //check update if enable
    NSInteger dontCheckUpdate = [[NSUserDefaults standardUserDefaults] integerForKey:@"DontCheckUpdate"];
    (void)dontCheckUpdate; // MacKeyViet: ban tu build, khong tu cap nhat ve OpenKey goc
    
    //correct run on startup
    NSInteger val = [[NSUserDefaults standardUserDefaults] integerForKey:@"RunOnStartup"];
    [appDelegate setRunOnStartup:val];
}

- (BOOL)applicationShouldHandleReopen:(NSApplication *)sender hasVisibleWindows:(BOOL)flag {
    [self onControlPanelSelected];
    return YES;
}

- (void)applicationWillTerminate:(NSNotification *)aNotification {
    // Insert code here to tear down your application
}

-(void) createStatusBarMenu {
    NSStatusBar *statusBar = [NSStatusBar systemStatusBar];
    // Tren may co tai tho, bieu tuong moi duoc xep ben trai cung va bi an khi thanh menu day.
    // Lan chay dau, xin vi tri sat ben phai; sau do nguoi dung van Command-keo de doi cho.
    NSString* positionKey = [@"NSStatusItem Preferred Position " stringByAppendingString:MKV_STATUS_ITEM_NAME];
    if ([[NSUserDefaults standardUserDefaults] objectForKey:positionKey] == nil) {
        [[NSUserDefaults standardUserDefaults] setDouble:1 forKey:positionKey];
    }
    statusItem = [statusBar statusItemWithLength:NSVariableStatusItemLength];
    statusItem.autosaveName = MKV_STATUS_ITEM_NAME;
    statusItem.visible = YES;
    statusItem.button.image = MKVBadgeImage(@"Vi", YES, NO);
    
    theMenu = [[NSMenu alloc] initWithTitle:@""];
    [theMenu setAutoenablesItems:NO];
    theMenu.delegate = self;
    
    // Dong trang thai (cap nhat moi lan mo menu)
    mnuStatusLine = [theMenu addItemWithTitle:@"Bộ gõ đang hoạt động" action:nil keyEquivalent:@""];
    mnuStatusLine.enabled = NO;
    [theMenu addItem:[NSMenuItem separatorItem]];
    
    menuInputMethod = [theMenu addItemWithTitle:@"Tiếng Việt"
                                                     action:@selector(onInputMethodSelected)
                                              keyEquivalent:@""];
    menuInputMethod.image = MKVSymbol(@"character.bubble");
    NSMenuItem* menuInputType = [theMenu addItemWithTitle:@"Kiểu gõ" action:nil keyEquivalent:@""];
    menuInputType.image = MKVSymbol(@"keyboard");
    
    [theMenu addItem:[NSMenuItem separatorItem]];
    
    mnuUnicode = [theMenu addItemWithTitle:@"Unicode dựng sẵn" action:@selector(onCodeSelected:) keyEquivalent:@""];
    mnuUnicode.tag = 0;
    mnuTCVN = [theMenu addItemWithTitle:@"TCVN3 (ABC)" action:@selector(onCodeSelected:) keyEquivalent:@""];
    mnuTCVN.tag = 1;
    mnuVNIWindows = [theMenu addItemWithTitle:@"VNI Windows" action:@selector(onCodeSelected:) keyEquivalent:@""];
    mnuVNIWindows.tag = 2;
    NSMenuItem* menuCode = [theMenu addItemWithTitle:@"Bảng mã khác" action:nil keyEquivalent:@""];
    
    [theMenu addItem:[NSMenuItem separatorItem]];
    
    mnuQuickConvert = [theMenu addItemWithTitle:@"Chuyển mã nhanh" action:@selector(onQuickConvert) keyEquivalent:@""];
    mnuQuickConvert.image = MKVSymbol(@"bolt");
    [[theMenu addItemWithTitle:@"Công cụ chuyển mã…" action:@selector(onConvertTool) keyEquivalent:@""] setImage:MKVSymbol(@"arrow.left.arrow.right")];
    [[theMenu addItemWithTitle:@"Gõ tắt…" action:@selector(onMacroSelected) keyEquivalent:@""] setImage:MKVSymbol(@"text.badge.plus")];
    
    [theMenu addItem:[NSMenuItem separatorItem]];
    
    NSMenuItem* restartItem = [theMenu addItemWithTitle:@"Khởi động lại bộ gõ" action:@selector(onRestartEngine) keyEquivalent:@""];
    restartItem.image = MKVSymbol(@"arrow.clockwise");
    restartItem.attributedTitle = [[NSAttributedString alloc] initWithString:@"Khởi động lại bộ gõ"
        attributes:@{NSFontAttributeName: [NSFont menuFontOfSize:0], NSForegroundColorAttributeName: MKVAccent()}];
    [[theMenu addItemWithTitle:@"Tình trạng bộ gõ…" action:@selector(onShowStatus) keyEquivalent:@""] setImage:MKVSymbol(@"waveform.path.ecg")];
    
    [theMenu addItem:[NSMenuItem separatorItem]];
    
    [[theMenu addItemWithTitle:@"Cài đặt…" action:@selector(onControlPanelSelected) keyEquivalent:@","] setImage:MKVSymbol(@"gearshape")];
    [[theMenu addItemWithTitle:@"Giới thiệu" action:@selector(onAboutSelected) keyEquivalent:@""] setImage:MKVSymbol(@"info.circle")];
    [[theMenu addItemWithTitle:@"Thoát" action:@selector(terminate:) keyEquivalent:@"q"] setImage:MKVSymbol(@"power")];
    
    
    [self setInputTypeMenu:menuInputType];
    [self setCodeMenu:menuCode];
    
    //set menu
    [statusItem setMenu:theMenu];
    
    [self fillData];
    [self startSecureInputMonitor];
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self logStatusItemPlacement];
    });
}

// Ghi vi tri bieu tuong tren thanh menu vao nhat ky, de chan doan loi "khong thay bieu tuong".
-(void)logStatusItemPlacement {
    NSWindow* w = statusItem.button.window;
    NSScreen* screen = w.screen;
    BOOL underNotch = NO;
    if (screen.safeAreaInsets.top > 0) {
        underNotch = NSMinX(w.frame) < NSMinX(screen.auxiliaryTopRightArea);
    }
    MKVLog(@"Bieu tuong menu: visible=%d frame=%@ man hinh=%@ hien thi=%d bi tai tho che=%d",
           statusItem.visible, w ? NSStringFromRect(w.frame) : @"(khong co)", screen.localizedName ?: @"(khong co)",
           (w.occlusionState & NSWindowOcclusionStateVisible) != 0, underNotch);
}

-(void)setQuickConvertString {
    NSMutableString* hotKey = [NSMutableString stringWithString:@""];
    bool hasAdd = false;
    if (convertToolHotKey & 0x100) {
        [hotKey appendString:@"⌃"];
        hasAdd = true;
    }
    if (convertToolHotKey & 0x200) {
        if (hasAdd)
            [hotKey appendString:@" + "];
        [hotKey appendString:@"⌥"];
        hasAdd = true;
    }
    if (convertToolHotKey & 0x400) {
        if (hasAdd)
            [hotKey appendString:@" + "];
        [hotKey appendString:@"⌘"];
        hasAdd = true;
    }
    if (convertToolHotKey & 0x800) {
        if (hasAdd)
            [hotKey appendString:@" + "];
        [hotKey appendString:@"⇧"];
        hasAdd = true;
    }
    
    unsigned short k = ((convertToolHotKey>>24) & 0xFF);
    if (k != 0xFE) {
        if (hasAdd)
            [hotKey appendString:@" + "];
        if (k == kVK_Space)
            [hotKey appendFormat:@"%@", @"␣ "];
        else
            [hotKey appendFormat:@"%c", k];
    }
    [mnuQuickConvert setTitle: hasAdd ? [NSString stringWithFormat:@"Chuyển mã nhanh - [%@]", [hotKey uppercaseString]] : @"Chuyển mã nhanh"];
}

-(void)loadDefaultConfig {
    vLanguage = 1; [[NSUserDefaults standardUserDefaults] setInteger:vLanguage forKey:@"InputMethod"];
    vInputType = 0; [[NSUserDefaults standardUserDefaults] setInteger:vInputType forKey:@"InputType"];
    vFreeMark = 0; [[NSUserDefaults standardUserDefaults] setInteger:vFreeMark forKey:@"FreeMark"];
    vCheckSpelling = 1; [[NSUserDefaults standardUserDefaults] setInteger:vCheckSpelling forKey:@"Spelling"];
    vCodeTable = 0; [[NSUserDefaults standardUserDefaults] setInteger:vCodeTable forKey:@"CodeTable"];
    vSwitchKeyStatus = DEFAULT_SWITCH_STATUS; [[NSUserDefaults standardUserDefaults] setInteger:vSwitchKeyStatus forKey:@"SwitchKeyStatus"];
    vQuickTelex = 0; [[NSUserDefaults standardUserDefaults] setInteger:vQuickTelex forKey:@"QuickTelex"];
    vUseModernOrthography = 0; [[NSUserDefaults standardUserDefaults] setInteger:vUseModernOrthography forKey:@"ModernOrthography"];
    vRestoreIfWrongSpelling = 0; [[NSUserDefaults standardUserDefaults] setInteger:vRestoreIfWrongSpelling forKey:@"RestoreIfInvalidWord"];
    vFixRecommendBrowser = 1; [[NSUserDefaults standardUserDefaults] setInteger:vFixRecommendBrowser forKey:@"FixRecommendBrowser"];
    vUseMacro = 1; [[NSUserDefaults standardUserDefaults] setInteger:vUseMacro forKey:@"UseMacro"];
    vUseMacroInEnglishMode = 0; [[NSUserDefaults standardUserDefaults] setInteger:vUseMacroInEnglishMode forKey:@"UseMacroInEnglishMode"];
    vSendKeyStepByStep = 0;[[NSUserDefaults standardUserDefaults] setInteger:vSendKeyStepByStep forKey:@"SendKeyStepByStep"];
    vUseSmartSwitchKey = 1;[[NSUserDefaults standardUserDefaults] setInteger:vUseSmartSwitchKey forKey:@"UseSmartSwitchKey"];
    vUpperCaseFirstChar = 0;[[NSUserDefaults standardUserDefaults] setInteger:vUpperCaseFirstChar forKey:@"UpperCaseFirstChar"];
    vTempOffSpelling = 0;[[NSUserDefaults standardUserDefaults] setInteger:vTempOffSpelling forKey:@"vTempOffSpelling"];
    vAllowConsonantZFWJ = 0;[[NSUserDefaults standardUserDefaults] setInteger:vAllowConsonantZFWJ forKey:@"vAllowConsonantZFWJ"];
    vQuickStartConsonant = 0;[[NSUserDefaults standardUserDefaults] setInteger:vQuickStartConsonant forKey:@"vQuickStartConsonant"];
    vQuickEndConsonant = 0;[[NSUserDefaults standardUserDefaults] setInteger:vQuickEndConsonant forKey:@"vQuickEndConsonant"];
    vRememberCode = 1;[[NSUserDefaults standardUserDefaults] setInteger:vRememberCode forKey:@"vRememberCode"];
    vOtherLanguage = 1;[[NSUserDefaults standardUserDefaults] setInteger:vOtherLanguage forKey:@"vOtherLanguage"];
    vTempOffOpenKey = 0;[[NSUserDefaults standardUserDefaults] setInteger:vTempOffOpenKey forKey:@"vTempOffOpenKey"];
    vShowIconOnDock = 0;[[NSUserDefaults standardUserDefaults] setInteger:vShowIconOnDock forKey:@"vShowIconOnDock"];
    vFixChromiumBrowser = 0;[[NSUserDefaults standardUserDefaults] setInteger:vFixChromiumBrowser forKey:@"vFixChromiumBrowser"];
    vPerformLayoutCompat = 0;[[NSUserDefaults standardUserDefaults] setInteger:vPerformLayoutCompat forKey:@"vPerformLayoutCompat"];

    [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"GrayIcon"]; // MacKeyViet: mac dinh dung bieu tuong mau
    [[NSUserDefaults standardUserDefaults] setInteger:1 forKey:@"RunOnStartup"];

    [self fillData];
    [viewController fillData];
}

-(void)setRunOnStartup:(BOOL)val {
    // MacKeyViet: SMAppService (macOS 13+), app tu hien trong Cai dat > Muc dang nhap.
    NSError* err = nil;
    SMAppService* service = [SMAppService mainAppService];
    if (val) {
        if (service.status != SMAppServiceStatusEnabled && ![service registerAndReturnError:&err]) {
            MKVLog(@"Khong bat duoc khoi dong cung may: %@", err);
        }
    } else {
        if (service.status == SMAppServiceStatusEnabled && ![service unregisterAndReturnError:&err]) {
            MKVLog(@"Khong tat duoc khoi dong cung may: %@", err);
        }
    }
}

-(void)setGrayIcon:(BOOL)val {
    [self fillData];
}

-(void)showIconOnDock:(BOOL)val {
    [NSApp setActivationPolicy: val ? NSApplicationActivationPolicyRegular : NSApplicationActivationPolicyAccessory];
}

#pragma mark -StatusBar menu data

- (void)setInputTypeMenu:(NSMenuItem*) parent {
    //sub for Kieu Go
    NSMenu *sub = [[NSMenu alloc] initWithTitle:@""];
    [sub setAutoenablesItems:NO];
    mnuTelex = [sub addItemWithTitle:@"Telex" action:@selector(onInputTypeSelected:) keyEquivalent:@""];
    mnuTelex.tag = 0;
    mnuVNI = [sub addItemWithTitle:@"VNI" action:@selector(onInputTypeSelected:) keyEquivalent:@""];
    mnuVNI.tag = 1;
    mnuSimpleTelex1 = [sub addItemWithTitle:@"Simple Telex 1" action:@selector(onInputTypeSelected:) keyEquivalent:@""];
    mnuSimpleTelex1.tag = 2;
    mnuSimpleTelex2 = [sub addItemWithTitle:@"Simple Telex 2" action:@selector(onInputTypeSelected:) keyEquivalent:@""];
    mnuSimpleTelex2.tag = 3;
    [theMenu setSubmenu:sub forItem:parent];
}

- (void)setCodeMenu:(NSMenuItem*) parent {
    //sub for Code
    NSMenu *sub = [[NSMenu alloc] initWithTitle:@""];
    [sub setAutoenablesItems:NO];
    mnuUnicodeComposite = [sub addItemWithTitle:@"Unicode tổ hợp" action:@selector(onCodeSelected:) keyEquivalent:@""];
    mnuUnicodeComposite.tag = 3;
    mnuVietnameseLocaleCP1258 = [sub addItemWithTitle:@"Vietnamese Locale CP 1258" action:@selector(onCodeSelected:) keyEquivalent:@""];
    mnuVietnameseLocaleCP1258.tag = 4;
    
    [theMenu setSubmenu:sub forItem:parent];
}

#pragma mark - MacKeyViet: bieu tuong va canh bao Nhap an toan
- (void)updateStatusIcon {
    if (_secureState.warning) {
        NSString* app = MKVSecureInputAppName() ?: @"Một ứng dụng";
        statusItem.button.image = MKVWarningImage();
        statusItem.button.toolTip = [NSString stringWithFormat:@"%@ đang khóa bàn phím. %@", app, MKVSecureInputAdvice(app)];
    } else {
        BOOL vietnamese = [[NSUserDefaults standardUserDefaults] integerForKey:@"InputMethod"] == 1;
        BOOL grayIcon = [[NSUserDefaults standardUserDefaults] integerForKey:@"GrayIcon"] != 0;
        statusItem.button.image = MKVBadgeImage(vietnamese ? @"Vi" : @"En", vietnamese, grayIcon);
        statusItem.button.toolTip = nil;
    }
    statusItem.button.alternateImage = nil;
}

- (void)startSecureInputMonitor {
    if (_secureTimer) return;
    __weak AppDelegate* weakSelf = self;
    _secureTimer = [NSTimer timerWithTimeInterval:2.0 repeats:YES block:^(NSTimer* timer) {
        [weakSelf checkSecureInput];
    }];
    _secureTimer.tolerance = 0.5;
    [[NSRunLoop mainRunLoop] addTimer:_secureTimer forMode:NSRunLoopCommonModes];
}

- (void)checkSecureInput {
    BOOL secure = IsSecureEventInputEnabled();
    MKVSecureAction action = MKVSecureStep(&_secureState, secure, secure && MKVScreenIsLocked(),
                                           [NSProcessInfo processInfo].systemUptime);
    if (action == MKVSecureShowWarning) {
        MKVLog(@"Nhap an toan dang bat boi %@.", MKVSecureInputAppName() ?: @"(khong ro)");
        [self updateStatusIcon];
    } else if (action == MKVSecureNotify) {
        MKVPostSecureNotification(MKVSecureInputAppName() ?: @"Một ứng dụng");
    } else if (action == MKVSecureClear) {
        MKVLog(@"Het canh bao Nhap an toan.");
        [[UNUserNotificationCenter currentNotificationCenter] removeDeliveredNotificationsWithIdentifiers:@[MKV_SECURE_NOTIFICATION_ID]];
        [self updateStatusIcon];
    }
}

- (void) fillData {
    //fill data
    NSInteger intInputMethod = [[NSUserDefaults standardUserDefaults] integerForKey:@"InputMethod"];
    [menuInputMethod setState:intInputMethod == 1 ? NSControlStateValueOn : NSControlStateValueOff];
    [self updateStatusIcon];
    vLanguage = (int)intInputMethod;
    
    NSInteger intInputType = [[NSUserDefaults standardUserDefaults] integerForKey:@"InputType"];
    [mnuTelex setState:NSControlStateValueOff];
    [mnuVNI setState:NSControlStateValueOff];
    [mnuSimpleTelex1 setState:NSControlStateValueOff];
    [mnuSimpleTelex2 setState:NSControlStateValueOff];
    if (intInputType == 0) {
        [mnuTelex setState:NSControlStateValueOn];
    } else if (intInputType == 1) {
        [mnuVNI setState:NSControlStateValueOn];
    } else if (intInputType == 2) {
        [mnuSimpleTelex1 setState:NSControlStateValueOn];
    } else if (intInputType == 3) {
        [mnuSimpleTelex2 setState:NSControlStateValueOn];
    }
    vInputType = (int)intInputType;
    
    NSInteger intSwitchKeyStatus = [[NSUserDefaults standardUserDefaults] integerForKey:@"SwitchKeyStatus"];
    vSwitchKeyStatus = (int)intSwitchKeyStatus;
    if (vSwitchKeyStatus == 0)
        vSwitchKeyStatus = DEFAULT_SWITCH_STATUS;
    
    NSInteger intCode = [[NSUserDefaults standardUserDefaults] integerForKey:@"CodeTable"];
    [mnuUnicode setState:NSControlStateValueOff];
    [mnuTCVN setState:NSControlStateValueOff];
    [mnuVNIWindows setState:NSControlStateValueOff];
    [mnuUnicodeComposite setState:NSControlStateValueOff];
    [mnuVietnameseLocaleCP1258 setState:NSControlStateValueOff];
    if (intCode == 0) {
        [mnuUnicode setState:NSControlStateValueOn];
    } else if (intCode == 1) {
        [mnuTCVN setState:NSControlStateValueOn];
    } else if (intCode == 2) {
        [mnuVNIWindows setState:NSControlStateValueOn];
    } else if (intCode == 3) {
        [mnuUnicodeComposite setState:NSControlStateValueOn];
    } else if (intCode == 4) {
        [mnuVietnameseLocaleCP1258 setState:NSControlStateValueOn];
    }
    vCodeTable = (int)intCode;
    
    //
    NSInteger intRunOnStartup = [[NSUserDefaults standardUserDefaults] integerForKey:@"RunOnStartup"];
    [self setRunOnStartup:intRunOnStartup ? YES : NO];

}

-(void)onImputMethodChanged:(BOOL)willNotify {
    NSInteger intInputMethod = [[NSUserDefaults standardUserDefaults] integerForKey:@"InputMethod"];
    if (intInputMethod == 0)
        intInputMethod = 1;
    else
        intInputMethod = 0;
    vLanguage = (int)intInputMethod;
    [[NSUserDefaults standardUserDefaults] setInteger:intInputMethod forKey:@"InputMethod"];

    [self fillData];
    [viewController fillData];
    
    if (willNotify)
        OnInputMethodChanged();
}

#pragma mark -StatusBar menu action
- (void)onInputMethodSelected {
    [self onImputMethodChanged:YES];
}

- (void)onInputTypeSelected:(id)sender {
    NSMenuItem *menuItem = (NSMenuItem*) sender;
    [self onInputTypeSelectedIndex:(int)menuItem.tag];
}

- (void)onInputTypeSelectedIndex:(int)index {
    [[NSUserDefaults standardUserDefaults] setInteger:index forKey:@"InputType"];
    vInputType = index;
    [self fillData];
    [viewController fillData];
}

- (void)onCodeTableChanged:(int)index {
    [[NSUserDefaults standardUserDefaults] setInteger:index forKey:@"CodeTable"];
    vCodeTable = index;
    [self fillData];
    [viewController fillData];
    OnTableCodeChange();
}

- (void)onCodeSelected:(id)sender {
    NSMenuItem *menuItem = (NSMenuItem*) sender;
    [self onCodeTableChanged:(int)menuItem.tag];
}

-(void)onConvertTool {
    if (_convertWC == nil) {
        _convertWC = [[NSStoryboard storyboardWithName:@"Main" bundle:nil] instantiateControllerWithIdentifier:@"ConvertWindow"];
    }
    //[OpenKeyManager showDockIcon:YES];
    if ([_convertWC.window isVisible])
        return;
    MKVStyleWindow(_convertWC.window);
    [_convertWC.window makeKeyAndOrderFront:nil];
    [_convertWC.window setLevel:NSFloatingWindowLevel];
}

-(void)onQuickConvert {
    if ([OpenKeyManager quickConvert]) {
        if (!convertToolDontAlertWhenCompleted) {
            [OpenKeyManager showMessage: nil message:@"Chuyển mã thành công!" subMsg:@"Kết quả đã được lưu trong clipboard."];
        }
    } else {
        [OpenKeyManager showMessage: nil message:@"Không có dữ liệu trong clipboard!" subMsg:@"Hãy sao chép một đoạn text để chuyển đổi!"];
    }
}

-(void) onControlPanelSelected {
    [[MKVSettingsWindowController shared] show];
}

-(NSString*)secureInputAppName {
    return MKVSecureInputAppName();
}

-(NSString*)secureInputAdviceFor:(NSString*)appName {
    return MKVSecureInputAdvice(appName);
}

// Cua so cai dat cu, cho cac trang chua chuyen sang giao dien moi.
-(void)openLegacySettingsTab:(NSInteger)tab {
    if (_mainWC == nil) {
        _mainWC = [[NSStoryboard storyboardWithName:@"Main" bundle:nil] instantiateControllerWithIdentifier:@"OpenKey"];
    }
    MKVStyleWindow(_mainWC.window);
    [(ViewController*)_mainWC.contentViewController showTab:tab];
    MKVActivateApp();
    [_mainWC.window makeKeyAndOrderFront:nil];
    [_mainWC.window setLevel:NSFloatingWindowLevel];
}

-(void) onMacroSelected {
    if (_macroWC == nil) {
        _macroWC = [[NSStoryboard storyboardWithName:@"Main" bundle:nil] instantiateControllerWithIdentifier:@"MacroWindow"];
    }
    //[OpenKeyManager showDockIcon:YES];
    if ([_macroWC.window isVisible])
        return;
    
    MKVStyleWindow(_macroWC.window);
    [_macroWC.window makeKeyAndOrderFront:nil];
    [_macroWC.window setLevel:NSFloatingWindowLevel];
}

-(void) onAboutSelected {
    if (_aboutWC == nil) {
        _aboutWC = [[NSStoryboard storyboardWithName:@"Main" bundle:nil] instantiateControllerWithIdentifier:@"AboutWindow"];
    }
    //[OpenKeyManager showDockIcon:YES];
    if ([_aboutWC.window isVisible])
        return;

    MKVStyleWindow(_aboutWC.window);
    [_aboutWC.window makeKeyAndOrderFront:nil];
    [_aboutWC.window setLevel:NSFloatingWindowLevel];
}

#pragma mark -Short key event
-(void)onSwitchLanguage {
    [self onInputMethodSelected];
    [viewController fillData];
}

#pragma mark Reset OpenKey after mac computer awake
-(void)receiveWakeNote: (NSNotification*)note {
    // MacKeyViet FIX: ban goc go tap khi ngu va tao lai khi thuc; neu luc thuc tao that bai
    // (quyen Tro nang/WindowServer chua san sang) thi bo go chet han. Nay tao lai co tri hoan
    // va watchdog se tiep tuc thu cho den khi thanh cong.
    MKVLog(@"May vua thuc day.");
    RequestNewSession();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (![OpenKeyManager isTapHealthy]) {
            [OpenKeyManager restartEventTap];
        }
    });
}

-(void)receiveSleepNote: (NSNotification*)note {
    // Khong go event tap khi ngu nua (nguyen nhan gay mat go sau khi mo may).
    MKVLog(@"May chuan bi ngu.");
    RequestNewSession();
}

-(void)receiveSessionDidBecomeActive: (NSNotification*)note {
    // Doi user / mo khoa man hinh: kiem tra va khoi phuc bo go.
    MKVLog(@"Phien dang nhap active tro lai.");
    RequestNewSession();
    if (![OpenKeyManager isTapHealthy]) {
        [OpenKeyManager restartEventTap];
    }
}

#pragma mark -MacKeyViet menu actions
- (void)menuNeedsUpdate:(NSMenu *)menu {
    if (menu != theMenu || mnuStatusLine == nil) return;
    BOOL ok = [OpenKeyManager isTapHealthy];
    NSString* secureApp = MKVSecureInputAppName();
    NSString* text = ok ? @"●  Bộ gõ đang hoạt động" : @"●  Bộ gõ đang tạm ngừng";
    NSColor* color = ok ? [NSColor systemGreenColor] : MKVAccent();
    if (ok && secureApp) {
        text = [NSString stringWithFormat:@"⚠︎  %@ đang khóa bàn phím (Nhập an toàn)", secureApp];
        color = [NSColor systemOrangeColor];
    }
    mnuStatusLine.attributedTitle = [[NSAttributedString alloc] initWithString:text
        attributes:@{NSFontAttributeName: [NSFont systemFontOfSize:12 weight:NSFontWeightSemibold],
                     NSForegroundColorAttributeName: color}];
}

-(void)onRestartEngine {
    BOOL ok = [OpenKeyManager restartEventTap];
    RequestNewSession();
    if (ok) {
        NSBeep();
    } else {
        [self askPermission];
    }
}

-(void)onShowStatus {
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:@"MacKeyViet - Tình trạng bộ gõ"];
    NSString* secureApp = MKVSecureInputAppName();
    NSString* secureInfo = secureApp
        ? [NSString stringWithFormat:@"\n\n⚠️ %@ đang bật Nhập an toàn (Secure Input). Trong lúc này macOS không cho bộ gõ nào nhận phím. %@", secureApp, MKVSecureInputAdvice(secureApp)]
        : @"";
    [alert setInformativeText:[NSString stringWithFormat:@"%@\n\nQuyền Trợ năng: %@\nNhật ký: %@%@",
                               [OpenKeyManager statusDescription],
                               AXIsProcessTrusted() ? @"đã cấp" : @"CHƯA cấp",
                               [OpenKeyManager logFilePath], secureInfo]];
    [alert addButtonWithTitle:@"OK"];
    [alert addButtonWithTitle:@"Mở nhật ký"];
    [alert addButtonWithTitle:@"Khởi động lại bộ gõ"];
    [alert.window setLevel:NSStatusWindowLevel];
    MKVActivateApp();
    NSModalResponse res = [alert runModal];
    if (res == NSAlertSecondButtonReturn) {
        [self onOpenLog];
    } else if (res == NSAlertThirdButtonReturn) {
        [self onRestartEngine];
    }
}

-(void)onOpenLog {
    NSString* path = [OpenKeyManager logFilePath];
    if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
        MKVLog(@"Tao file nhat ky.");
    }
    [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:path]];
}

-(void)receiveActiveSpaceChanged: (NSNotification*)note {
    RequestNewSession();
}

-(void)activeAppChanged: (NSNotification*)note {
    if (vUseSmartSwitchKey && [OpenKeyManager isInited]) {
        OnActiveAppChanged();
    }
}

-(void)registerSupportedNotification {
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(receiveWakeNote:)
                                                               name: NSWorkspaceDidWakeNotification object: NULL];
    
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(receiveSleepNote:)
                                                               name: NSWorkspaceWillSleepNotification object: NULL];
    
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(receiveActiveSpaceChanged:)
                                                               name: NSWorkspaceActiveSpaceDidChangeNotification object: NULL];
    
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(activeAppChanged:)
                                                               name: NSWorkspaceDidActivateApplicationNotification object: NULL];
    
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(receiveSessionDidBecomeActive:)
                                                               name: NSWorkspaceSessionDidBecomeActiveNotification object: NULL];
    
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(receiveSessionDidBecomeActive:)
                                                               name: NSWorkspaceScreensDidWakeNotification object: NULL];
}
@end
