//
//  SJLogUtils.h
//  sijia_base_kit
//
//  Created by Sijia on 2023/11/17.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SJLogUtils : NSObject

#pragma mark - Debug
+ (void)logD:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag;

+ (void)logD:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag
        tag1:(NSString * _Nullable)tag1
        tag2:(NSString * _Nullable)tag2
        tag3:(NSString * _Nullable)tag3;

#pragma mark - Info
+ (void)logI:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag;

+ (void)logI:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag
        tag1:(NSString * _Nullable)tag1
        tag2:(NSString * _Nullable)tag2
        tag3:(NSString * _Nullable)tag3;

#pragma mark - Error
+ (void)logE:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag;

+ (void)logE:(NSString * _Nonnull)msg
       extra:(NSString * _Nullable)extra
         tag:(NSString * _Nonnull)tag
        tag1:(NSString * _Nullable)tag1
        tag2:(NSString * _Nullable)tag2
        tag3:(NSString * _Nullable)tag3;

@end

NS_ASSUME_NONNULL_END
