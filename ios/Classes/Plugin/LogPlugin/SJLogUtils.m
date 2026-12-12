//
//  SJLogUtils.m
//  sijia_base_kit
//
//  Created by Sijia on 2023/11/17.
//

#import "SJLogUtils.h"
#import "SJLogBridge.h"

@implementation SJLogUtils

#pragma mark - Debug

+ (void)logD:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag {
    [SJLogUtils _send:msg extra:extra level:SJLogDebug tag:tag tag1:nil tag2:nil tag3:nil];
}

+ (void)logD:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag
        tag1:(NSString * _Nullable)tag1
        tag2:(NSString * _Nullable)tag2
        tag3:(NSString * _Nullable)tag3 {
    [SJLogUtils _send:msg extra:extra level:SJLogDebug tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
}

#pragma mark - Info

+ (void)logI:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag {
    [SJLogUtils _send:msg extra:extra level:SJLogInfo tag:tag tag1:nil tag2:nil tag3:nil];
}

+ (void)logI:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag
        tag1:(NSString * _Nullable)tag1
        tag2:(NSString * _Nullable)tag2
        tag3:(NSString * _Nullable)tag3 {
    [SJLogUtils _send:msg extra:extra level:SJLogInfo tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
}

#pragma mark - Error

+ (void)logE:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag {
    [SJLogUtils _send:msg extra:extra level:SJLogError tag:tag tag1:nil tag2:nil tag3:nil];
}

+ (void)logE:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag
        tag1:(NSString * _Nullable)tag1
        tag2:(NSString * _Nullable)tag2
        tag3:(NSString * _Nullable)tag3 {
    [SJLogUtils _send:msg extra:extra level:SJLogError tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
}

#pragma mark - Send

+ (void)_send:(NSString * _Nonnull)msg
        extra:(NSString * _Nullable)extra
        level:(SJLogLevel)level
          tag:(NSString * _Nonnull)tag
         tag1:(NSString * _Nullable)tag1
         tag2:(NSString * _Nullable)tag2
         tag3:(NSString * _Nullable)tag3 {
    //
    SJLogDO *log = [[SJLogDO alloc] init];
    log.level = level;
    log.msg = msg;
    log.extra = extra;
    log.tag = tag;
    log.tag1 = tag1;
    log.tag2 = tag2;
    log.tag3 = tag3;
    
    //
    if ([SJLogBridge shared].log) {
        [SJLogBridge shared].log(log);
    }
}

@end
