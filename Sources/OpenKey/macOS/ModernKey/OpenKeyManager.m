//
//  OpenKeyManager.m
//  OpenKey
//
//  Created by Tuyen on 1/27/19.
//  Copyright © 2019 Tuyen Mai. All rights reserved.
//

#import "OpenKeyManager.h"
#import <ApplicationServices/ApplicationServices.h>

extern void OpenKeyInit(void);

extern CGEventRef OpenKeyCallback(CGEventTapProxy proxy,
                                  CGEventType type,
                                  CGEventRef event,
                                  void *refcon);

extern NSString* ConvertUtil(NSString* str);

@interface OpenKeyManager ()

@end

@implementation OpenKeyManager {

}
static BOOL _isInited = NO;
NSString* const MKVAccessibilityLostNotification = @"MKVAccessibilityLost";

static CFMachPortRef      eventTap;
static CGEventMask        eventMask;
static CFRunLoopSourceRef runLoopSource;

+(BOOL)isInited {
    return _isInited;
}

#pragma mark - MacKeyViet: event tap reliability

static NSTimer*   _watchdogTimer = nil;
static NSUInteger _tapDisabledCount = 0;
static NSUInteger _tapRecreatedCount = 0;
static NSDate*    _lastRecoverTime = nil;

/* Ghi nhat ky chan doan vao ~/Library/Logs/MacKeyViet.log (toi da ~1MB). */
void MKVLog(NSString* format, ...) {
    va_list args;
    va_start(args, format);
    NSString* msg = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    NSLog(@"[MacKeyViet] %@", msg);
    @try {
        NSString* path = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Logs/MacKeyViet.log"];
        NSFileManager* fm = [NSFileManager defaultManager];
        NSDictionary* attrs = [fm attributesOfItemAtPath:path error:nil];
        if (attrs && [attrs fileSize] > 1024 * 1024) {
            [fm removeItemAtPath:path error:nil];
        }
        if (![fm fileExistsAtPath:path]) {
            [fm createFileAtPath:path contents:nil attributes:nil];
        }
        NSDateFormatter* df = [[NSDateFormatter alloc] init];
        df.dateFormat = @"yyyy-MM-dd HH:mm:ss";
        NSString* line = [NSString stringWithFormat:@"%@  %@\n", [df stringFromDate:[NSDate date]], msg];
        NSFileHandle* fh = [NSFileHandle fileHandleForWritingAtPath:path];
        [fh seekToEndOfFile];
        [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
        [fh closeFile];
    } @catch (NSException* e) {
    }
}

/* Goi tu OpenKeyCallback khi macOS bao event tap da bi tat
 * (kCGEventTapDisabledByTimeout / kCGEventTapDisabledByUserInput).
 * Day la nguyen nhan chinh cua loi "dang go thi mat tieng Viet". */
void OpenKeyReEnableTap(CGEventType reason) {
    _tapDisabledCount++;
    MKVLog(@"Event tap bi macOS tat (ly do=%@), dang bat lai. Tong so lan: %lu",
           reason == kCGEventTapDisabledByTimeout ? @"timeout" : @"user input",
           (unsigned long)_tapDisabledCount);
    // Mat quyen Tro nang ma van bat lai tap thi macOS tat tiep, lap lai va co the lam khung
    // ban phim/chuot. Khi do khong bat lai, ma go tap sau khi ham bat phim tra ve.
    if (!AXIsProcessTrusted()) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [OpenKeyManager releaseTapIfPermissionLost];
        });
        return;
    }
    if (eventTap) {
        CGEventTapEnable(eventTap, true);
    }
}

+(BOOL)initEventTap {
    if (_isInited)
        return true;
    
    static BOOL engineInited = NO;
    if (!engineInited) {
        //init modernKey (chi mot lan, tranh tao lai engine/macro moi lan tap duoc tao lai)
        OpenKeyInit();
        engineInited = YES;
    }
    
    // Create an event tap. We are interested in key presses.
    eventMask = ((1 << kCGEventKeyDown) |
                 (1 << kCGEventKeyUp) |
                 (1 << kCGEventFlagsChanged) |
                 (1 << kCGEventLeftMouseDown) |
                 (1 << kCGEventRightMouseDown) |
                 (1 << kCGEventLeftMouseDragged) |
                 (1 << kCGEventRightMouseDragged));
    
    eventTap = CGEventTapCreate(kCGSessionEventTap,
                                kCGHeadInsertEventTap,
                                0,
                                eventMask,
                                OpenKeyCallback,
                                NULL);
    
    if (!eventTap) {
        MKVLog(@"Khong tao duoc event tap (co the do thieu quyen Tro nang). Se thu lai.");
        [self startWatchdog];
        return NO;
    }
    
    _isInited = YES;
    
    // Create a run loop source.
    runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0);
    
    // Luon gan vao run loop CHINH (ke ca khi duoc goi tu noi khac).
    CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, kCFRunLoopCommonModes);
    
    // Enable the event tap.
    CGEventTapEnable(eventTap, true);
    
    MKVLog(@"Event tap da khoi tao.");
    [self startWatchdog];
    return YES;
}

+(BOOL)stopEventTap {
    if (_isInited) { //release all object
        CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, kCFRunLoopCommonModes);
        CFRelease(runLoopSource);
        runLoopSource = nil;
        
        CFMachPortInvalidate(eventTap);
        CFRelease(eventTap);
        eventTap = nil;
        
        _isInited = false;
    }
    return YES;
}

+(BOOL)releaseTapIfPermissionLost {
    if (!_isInited || AXIsProcessTrusted()) return NO;
    MKVLog(@"Mat quyen Tro nang trong luc dang chay: go event tap, cho cap lai quyen.");
    [self stopEventTap];
    [[NSNotificationCenter defaultCenter] postNotificationName:MKVAccessibilityLostNotification object:nil];
    return YES;
}

/* Tao lai hoan toan event tap (dung cho menu "Khoi dong lai bo go" va watchdog). */
+(BOOL)restartEventTap {
    MKVLog(@"Khoi dong lai event tap.");
    [self stopEventTap];
    _tapRecreatedCount++;
    _lastRecoverTime = [NSDate date];
    return [self initEventTap];
}

+(BOOL)isTapHealthy {
    return _isInited && eventTap != NULL && CGEventTapIsEnabled(eventTap) && CFMachPortIsValid(eventTap);
}

+(NSString*)statusDescription {
    NSDateFormatter* df = [[NSDateFormatter alloc] init];
    df.dateFormat = @"HH:mm:ss dd/MM";
    return [NSString stringWithFormat:@"Trạng thái: %@ · Bị macOS tắt: %lu lần · Tự khôi phục: %lu lần%@",
            [self isTapHealthy] ? @"đang hoạt động" : @"KHÔNG hoạt động",
            (unsigned long)_tapDisabledCount,
            (unsigned long)_tapRecreatedCount,
            _lastRecoverTime ? [NSString stringWithFormat:@" (lần cuối %@)", [df stringFromDate:_lastRecoverTime]] : @""];
}

/* Watchdog: moi 2 giay kiem tra event tap con song khong.
 * - Tap bi tat ma khong nhan duoc su kien bao -> bat lai.
 * - Mach port bi huy (sau ngu/thuc, doi user...) hoac tao that bai -> tao lai. */
+(void)startWatchdog {
    if (_watchdogTimer) return;
    _watchdogTimer = [NSTimer timerWithTimeInterval:2.0 repeats:YES block:^(NSTimer * _Nonnull timer) {
        [OpenKeyManager watchdogTick];
    }];
    _watchdogTimer.tolerance = 0.5;
    [[NSRunLoop mainRunLoop] addTimer:_watchdogTimer forMode:NSRunLoopCommonModes];
}

+(void)watchdogTick {
    static NSTimeInterval lastFailedAttempt = 0;
    if (!AXIsProcessTrusted()) {
        [self releaseTapIfPermissionLost]; // thu hoi quyen khong phai luc nao cung bao qua callback
        return; // chua co quyen Tro nang, khong lam gi duoc
    }
    if (!_isInited || eventTap == NULL) {
        // tao that bai thi cho 10 giay moi thu lai, tranh spam
        NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
        if (now - lastFailedAttempt < 10.0) return;
        if (![self restartEventTap]) lastFailedAttempt = now;
        return;
    }
    if (!CFMachPortIsValid(eventTap)) {
        MKVLog(@"Watchdog: mach port khong con hop le.");
        [self restartEventTap];
        return;
    }
    if (!CGEventTapIsEnabled(eventTap)) {
        MKVLog(@"Watchdog: event tap dang bi tat, bat lai.");
        CGEventTapEnable(eventTap, true);
        if (!CGEventTapIsEnabled(eventTap)) {
            [self restartEventTap];
        } else {
            _tapRecreatedCount++;
            _lastRecoverTime = [NSDate date];
        }
    }
}

+(NSString*)logFilePath {
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Logs/MacKeyViet.log"];
}

+(NSArray*)getTableCodes {
    return [[NSArray alloc] initWithObjects:
            @"Unicode",
            @"TCVN3 (ABC)",
            @"VNI Windows",
            @"Unicode tổ hợp",
            @"Vietnamese Locale CP 1258", nil];
}

+(NSString*)getBuildDate {
    return [NSString stringWithUTF8String:__DATE__];
}

#pragma mark -Convert feature
+(BOOL)quickConvert {
    NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
    NSString *htmlString = [pasteboard stringForType:NSPasteboardTypeHTML];
    NSString *rawString = [pasteboard stringForType:NSPasteboardTypeString];
    bool converted = false;
    if (htmlString != nil) {
        htmlString = ConvertUtil(htmlString);
        converted = true;
    }
    if (rawString != nil) {
        rawString = ConvertUtil(rawString);
        converted = true;
    }
    if (converted) {
        [pasteboard clearContents];
        if (htmlString != nil)
            [pasteboard setString:htmlString forType:NSPasteboardTypeHTML];
        if (rawString != nil)
            [pasteboard setString:rawString forType:NSPasteboardTypeString];
        
        return YES;
    }
    return NO;
}

+(void)showMessage:(NSWindow*)window message:(NSString*)msg subMsg:(NSString*)subMsg {
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:msg];
    [alert setInformativeText:subMsg];
    [alert addButtonWithTitle:@"OK"];
    if (window) {
        [alert beginSheetModalForWindow:window completionHandler:^(NSModalResponse returnCode) {
        }];
    } else {
        [alert runModal];
    }
}

#pragma mark -AutoUpdate feature

+(void)checkNewVersion:(NSWindow*)parent callbackFunc:(CheckNewVersionCallback) callback {
    // MacKeyViet: ban fork tu build, KHONG kiem tra/tai cap nhat tu OpenKey goc
    // (neu khong, trinh cap nhat se ghi de bang OpenKey ban cu).
    if (callback != nil) {
        callback();
        [self showMessage:parent message:@"MacKeyViet là bản tự build"
                   subMsg:@"Không có cập nhật tự động. Hãy build lại từ mã nguồn khi có thay đổi."];
    }
    return;
}

@end
