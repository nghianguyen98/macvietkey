//
//  MKVToolsBridge.mm
//  MacKeyViet
//

#import <Carbon/Carbon.h>
#import "MKVToolsBridge.h"
#import "AppDelegate.h"
#import "OpenKeyManager.h"
#include "Engine.h"
#include "ConvertTool.h"

extern AppDelegate* appDelegate;

@implementation MKVMacro
- (instancetype)initWithName:(NSString*)name content:(NSString*)content {
    if ((self = [super init])) {
        _name = [name copy];
        _content = [content copy];
    }
    return self;
}
@end

// Neu engine chua khoi tao (chua co quyen Tro nang) thi nap bang go tat tu dia truoc,
// tranh ghi de mat du lieu da luu.
static void MKVEnsureMacrosLoaded(void) {
    static BOOL loaded = NO;
    if (loaded) return;
    loaded = YES;
    if ([OpenKeyManager isInited]) return;
    NSData* data = [[NSUserDefaults standardUserDefaults] objectForKey:@"macroData"];
    if (data.length > 0) initMacroMap((const Byte*)data.bytes, (int)data.length);
}

static void MKVPersistMacros(void) {
    std::vector<Byte> bytes;
    getMacroSaveData(bytes);
    [[NSUserDefaults standardUserDefaults] setObject:[NSData dataWithBytes:bytes.data() length:bytes.size()]
                                              forKey:@"macroData"];
}

static void MKVSaveConvertHotKey(void) {
    [[NSUserDefaults standardUserDefaults] setInteger:convertToolHotKey forKey:@"convertToolHotKey"];
    [appDelegate setQuickConvertString];
}

static void MKVSetFlag(bool* variable, bool value, NSString* key) {
    *variable = value;
    [[NSUserDefaults standardUserDefaults] setInteger:value ? 1 : 0 forKey:key];
}

@implementation MKVToolsBridge

+ (NSArray<MKVMacro*>*)macros {
    MKVEnsureMacrosLoaded();
    std::vector<std::vector<Uint32>> keys;
    std::vector<std::string> names, contents;
    getAllMacro(keys, names, contents);
    NSMutableArray<MKVMacro*>* result = [NSMutableArray array];
    for (size_t i = 0; i < names.size(); i++) {
        [result addObject:[[MKVMacro alloc] initWithName:@(names[i].c_str()) ?: @""
                                                 content:@(contents[i].c_str()) ?: @""]];
    }
    [result sortUsingComparator:^NSComparisonResult(MKVMacro* a, MKVMacro* b) {
        return [a.name localizedStandardCompare:b.name];
    }];
    return result;
}

+ (BOOL)hasMacro:(NSString*)name {
    MKVEnsureMacrosLoaded();
    return name.length > 0 && hasMacro(std::string(name.UTF8String));
}

+ (BOOL)saveMacro:(NSString*)name content:(NSString*)content {
    if (name.length == 0 || content.length == 0) return NO;
    MKVEnsureMacrosLoaded();
    addMacro(std::string(name.UTF8String), std::string(content.UTF8String));
    MKVPersistMacros();
    return YES;
}

+ (BOOL)deleteMacro:(NSString*)name {
    MKVEnsureMacrosLoaded();
    if (name.length == 0 || !deleteMacro(std::string(name.UTF8String))) return NO;
    MKVPersistMacros();
    return YES;
}

+ (void)importMacrosFromPath:(NSString*)path keepExisting:(BOOL)keep {
    MKVEnsureMacrosLoaded();
    readFromFile(std::string(path.fileSystemRepresentation), keep);
    MKVPersistMacros();
}

+ (void)exportMacrosToPath:(NSString*)path {
    MKVEnsureMacrosLoaded();
    saveToFile(std::string(path.fileSystemRepresentation));
}

+ (NSInteger)fromCode { return convertToolFromCode; }
+ (void)setFromCode:(NSInteger)value {
    convertToolFromCode = (Uint8)value;
    [[NSUserDefaults standardUserDefaults] setInteger:value forKey:@"convertToolFromCode"];
}
+ (NSInteger)toCode { return convertToolToCode; }
+ (void)setToCode:(NSInteger)value {
    convertToolToCode = (Uint8)value;
    [[NSUserDefaults standardUserDefaults] setInteger:value forKey:@"convertToolToCode"];
}
+ (void)swapCodes {
    NSInteger from = self.fromCode;
    self.fromCode = self.toCode;
    self.toCode = from;
}

+ (NSInteger)letterCase {
    if (convertToolToAllCaps) return 1;
    if (convertToolToAllNonCaps) return 2;
    if (convertToolToCapsFirstLetter) return 3;
    if (convertToolToCapsEachWord) return 4;
    return 0;
}
+ (void)setLetterCase:(NSInteger)value {
    MKVSetFlag(&convertToolToAllCaps, value == 1, @"convertToolToAllCaps");
    MKVSetFlag(&convertToolToAllNonCaps, value == 2, @"convertToolToAllNonCaps");
    MKVSetFlag(&convertToolToCapsFirstLetter, value == 3, @"convertToolToCapsFirstLetter");
    MKVSetFlag(&convertToolToCapsEachWord, value == 4, @"convertToolToCapsEachWord");
}

+ (BOOL)removeMarks { return convertToolRemoveMark; }
+ (void)setRemoveMarks:(BOOL)value { MKVSetFlag(&convertToolRemoveMark, value, @"convertToolRemoveMark"); }

// Khoa luu "co thong bao", bien cua engine la "khong thong bao" (giong ban cu).
+ (BOOL)alertWhenDone { return !convertToolDontAlertWhenCompleted; }
+ (void)setAlertWhenDone:(BOOL)value {
    convertToolDontAlertWhenCompleted = !value;
    [[NSUserDefaults standardUserDefaults] setInteger:value ? 1 : 0 forKey:@"convertToolDontAlertWhenCompleted"];
}

+ (BOOL)convertHotKeyHasFlag:(NSInteger)flag { return (convertToolHotKey & (int)flag) != 0; }
+ (void)setConvertHotKeyFlag:(NSInteger)flag on:(BOOL)on {
    if (on) convertToolHotKey |= (int)flag;
    else convertToolHotKey &= ~(int)flag;
    MKVSaveConvertHotKey();
}
+ (NSString*)convertHotKeyName {
    unsigned int character = ((unsigned int)convertToolHotKey >> 24) & 0xFF;
    if (character == 0xFE || character == 0) return @"";
    if (character == kVK_Space) return @"Space";
    return [[NSString stringWithFormat:@"%c", (char)character] uppercaseString] ?: @"?";
}
+ (void)setConvertHotKeyCode:(unsigned short)keyCode character:(unsigned short)character {
    unsigned int status = (unsigned int)convertToolHotKey & 0x00FFFF00;
    status |= (keyCode & 0xFF) | ((unsigned int)(character & 0xFF) << 24);
    convertToolHotKey = (int)status;
    MKVSaveConvertHotKey();
}
+ (void)clearConvertHotKey { [self setConvertHotKeyCode:0xFE character:0xFE]; }

+ (BOOL)convertClipboard { return [OpenKeyManager quickConvert]; }

@end
