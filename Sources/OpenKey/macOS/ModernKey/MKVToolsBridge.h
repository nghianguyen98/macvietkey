//
//  MKVToolsBridge.h
//  MacKeyViet: cau noi cho trang Go tat va Chuyen ma (engine viet bang C++).
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface MKVMacro : NSObject
@property (nonatomic, copy, readonly) NSString* name;
@property (nonatomic, copy, readonly) NSString* content;
- (instancetype)initWithName:(NSString*)name content:(NSString*)content;
@end

@interface MKVToolsBridge : NSObject

// Bang go tat. Moi thay doi duoc luu ngay.
+ (NSArray<MKVMacro*>*)macros;
+ (BOOL)hasMacro:(NSString*)name;
+ (BOOL)saveMacro:(NSString*)name content:(NSString*)content;   // them moi hoac sua
+ (BOOL)deleteMacro:(NSString*)name;
+ (void)importMacrosFromPath:(NSString*)path keepExisting:(BOOL)keep;
+ (void)exportMacrosToPath:(NSString*)path;

// Chuyen ma
@property (class, nonatomic) NSInteger fromCode;
@property (class, nonatomic) NSInteger toCode;
+ (void)swapCodes;
@property (class, nonatomic) NSInteger letterCase;   // 0: giu nguyen, 1: HOA, 2: thuong, 3: hoa dau cau, 4: hoa moi tu
@property (class, nonatomic) BOOL removeMarks;
@property (class, nonatomic) BOOL alertWhenDone;
+ (BOOL)convertHotKeyHasFlag:(NSInteger)flag;
+ (void)setConvertHotKeyFlag:(NSInteger)flag on:(BOOL)on;
@property (class, nonatomic, readonly) NSString* convertHotKeyName;
+ (void)setConvertHotKeyCode:(unsigned short)keyCode character:(unsigned short)character;
+ (void)clearConvertHotKey;
+ (BOOL)convertClipboard;

@end

NS_ASSUME_NONNULL_END
