//
//  OpenKeyManager.h
//  ModernKey
//
//  Created by Tuyen on 1/27/19.
//  Copyright © 2019 Tuyen Mai. All rights reserved.
//

#ifndef OpenKeyManager_h
#define OpenKeyManager_h

#import <Cocoa/Cocoa.h>

typedef void (^CheckNewVersionCallback)(void);

#ifdef __cplusplus
extern "C" {
#endif
void MKVLog(NSString* format, ...) NS_FORMAT_FUNCTION(1,2);
void OpenKeyReEnableTap(CGEventType reason);
#ifdef __cplusplus
}
#endif

// Gui khi quyen Tro nang bi thu hoi trong luc bo go dang chay (event tap da duoc go).
extern NSString* const MKVAccessibilityLostNotification;

@interface OpenKeyManager : NSObject
+(BOOL)releaseTapIfPermissionLost;
+(BOOL)isInited;
+(BOOL)initEventTap;
+(BOOL)stopEventTap;
+(BOOL)restartEventTap;
+(BOOL)isTapHealthy;
+(NSString*)statusDescription;
+(NSString*)logFilePath;

+(NSArray*)getTableCodes;

+(NSString*)getBuildDate;
+(void)showMessage:(NSWindow*)window message:(NSString*)msg subMsg:(NSString*)subMsg;

+(BOOL)quickConvert;

+(void)checkNewVersion:(NSWindow*)parent callbackFunc:(CheckNewVersionCallback) callback;
@end

#endif /* OpenKeyManager_h */
