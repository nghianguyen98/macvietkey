//
//  MKVSettingsBridge.h
//  MacKeyViet: cau noi giua giao dien SwiftUI va cai dat/engine viet bang ObjC, C++.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface MKVSettingsBridge : NSObject

// Tuy chon bat/tat, theo khoa NSUserDefaults. Ghi se cap nhat luon bien cua engine.
+ (BOOL)boolForKey:(NSString*)key;
+ (void)setBool:(BOOL)value forKey:(NSString*)key;

@property (class, nonatomic) BOOL vietnamese;
@property (class, nonatomic) NSInteger inputType;
@property (class, nonatomic) NSInteger codeTable;
@property (class, nonatomic, readonly) NSArray<NSString*>* codeTableNames;

// Phim chuyen Viet/Anh. modifier: 0x100 ⌃, 0x200 ⌥, 0x400 ⌘, 0x800 ⇧, 0x8000 keu beep.
+ (BOOL)switchKeyHasFlag:(NSInteger)flag;
+ (void)setSwitchKeyFlag:(NSInteger)flag on:(BOOL)on;
@property (class, nonatomic, readonly) NSString* switchKeyName;   // "" neu chi dung phim bo tro
+ (void)setSwitchKeyCode:(unsigned short)keyCode character:(unsigned short)character;
+ (void)clearSwitchKey;

// Tinh trang bo go
@property (class, nonatomic, readonly) BOOL engineHealthy;
@property (class, nonatomic, readonly) BOOL accessibilityGranted;
@property (class, nonatomic, readonly, nullable) NSString* secureInputApp;
+ (NSString*)secureInputAdviceFor:(NSString*)app;
+ (void)restartEngine;

// He thong
@property (class, nonatomic) BOOL runOnStartup;
@property (class, nonatomic) BOOL showWindowOnStartup;
@property (class, nonatomic) BOOL grayIcon;
@property (class, nonatomic) BOOL showDockIcon;
+ (void)openLog;
+ (void)openAccessibilitySettings;
+ (void)restoreDefaults;

@property (class, nonatomic, readonly) NSString* versionString;

@end

NS_ASSUME_NONNULL_END
