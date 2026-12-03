// Test OpenKeyManager.m khi quyen Tro nang bi thu hoi. Cac ham he thong duoc thay bang ban gia.
#import <Cocoa/Cocoa.h>
#import <ApplicationServices/ApplicationServices.h>
#import "OpenKeyManager.h"

static Boolean trusted = true;
static bool tapEnabled = false;
static int enableCalls = 0, createCalls = 0, lostNotes = 0;

Boolean AXIsProcessTrusted(void) { return trusted; }
CFMachPortRef CGEventTapCreate(CGEventTapLocation tap, CGEventTapPlacement place, CGEventTapOptions options,
                               CGEventMask mask, CGEventTapCallBack callback, void* info) {
    createCalls++;
    return trusted ? CFMachPortCreate(NULL, NULL, NULL, NULL) : NULL;
}
void CGEventTapEnable(CFMachPortRef tap, bool enable) { if (enable) enableCalls++; tapEnabled = enable && trusted; }
bool CGEventTapIsEnabled(CFMachPortRef tap) { return tapEnabled; }

void OpenKeyInit(void) {}
CGEventRef OpenKeyCallback(CGEventTapProxy p, CGEventType t, CGEventRef e, void* r) { return e; }
NSString* ConvertUtil(NSString* s) { return s; }

static int passed = 0, failed = 0;
#define CHECK(x) do { if (x) passed++; else { failed++; printf("LOI dong %d: %s\n", __LINE__, #x); } } while (0)
static void spin(double s) { [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:s]]; }

int main(void) {
    @autoreleasepool {
        [[NSNotificationCenter defaultCenter] addObserverForName:MKVAccessibilityLostNotification object:nil
                                                           queue:nil usingBlock:^(NSNotification* n) { lostNotes++; }];
        CHECK([OpenKeyManager initEventTap] && [OpenKeyManager isTapHealthy]);

        // Con quyen: macOS tat tap thi bat lai nhu cu
        tapEnabled = false; int before = enableCalls;
        OpenKeyReEnableTap(kCGEventTapDisabledByTimeout);
        spin(0.1);
        CHECK(enableCalls == before + 1 && [OpenKeyManager isTapHealthy] && lostNotes == 0);

        // Mat quyen, biet qua callback: khong bat lai, go tap, bao mot lan
        trusted = false; tapEnabled = false; before = enableCalls;
        OpenKeyReEnableTap(kCGEventTapDisabledByTimeout);
        OpenKeyReEnableTap(kCGEventTapDisabledByTimeout);
        spin(0.2);
        CHECK(enableCalls == before && ![OpenKeyManager isInited] && lostNotes == 1);

        // Watchdog khong tao lai tap khi chua co quyen
        int creates = createCalls; spin(4.5);
        CHECK(createCalls == creates && lostNotes == 1);

        // Duoc cap lai: watchdog tu tao lai
        trusted = true; spin(3.0);
        CHECK([OpenKeyManager isTapHealthy]);

        // Mat quyen khong co callback: watchdog phat hien
        trusted = false; tapEnabled = false; spin(3.0);
        CHECK(![OpenKeyManager isInited] && lostNotes == 2);

        printf("Quyen Tro nang: %d ca dat, %d ca loi\n", passed, failed);
    }
    return failed ? 1 : 0;
}
