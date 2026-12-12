//
//  SJFlutterPluginSetup.m
//  App4iOS
//
//  Created by Sijia on 2022/09/02.
//

#import "SJFlutterPluginSetup.h"
#import <UIKit/UIKit.h>
#import <sijia_base_kit/SJLogBridge.h>
#import <sijia_base_kit/SJCrashBridge.h>
#import <sijia_base_kit/SJNetworkBridge.h>
#import <sijia_base_kit/SJPlatformInfoBridge.h>
#import <sijia_base_kit/SJJsonHelper.h>
#import "SJFlutterPluginHelper.h"
#import "SJLog.h"
#import "Runner-Swift.h"

@implementation SJFlutterPluginSetup

#pragma mark - Setup

+ (void)setup {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [SJFlutterPluginSetup setupLog];
        [SJFlutterPluginSetup setupCrash];
        [SJFlutterPluginSetup setupFileStorage];
        [SJFlutterPluginSetup setupNetwork];
        [SJFlutterPluginSetup setupPlatformInfo];
    });
}

#pragma mark - 日志 & 埋点

+ (void)setupLog {
    // 日志
    [[SJLogBridge shared] setLog:^(SJLogDO *log) {
        // NSLog(@"[FLog]%@", [log description]);
        switch (log.level) {
            case SJLogDebug:
                [SJLog d:log.msg extra:log.extra tag:log.tag tag1:log.tag1 tag2:log.tag2 tag3:log.tag3];
                break;
            case SJLogInfo:
                [SJLog i:log.msg extra:log.extra tag:log.tag tag1:log.tag1 tag2:log.tag2 tag3:log.tag3];
                break;
            case SJLogError:
                [SJLog e:log.msg extra:log.extra tag:log.tag tag1:log.tag1 tag2:log.tag2 tag3:log.tag3];
                break;
        }
    }];
    
    // 埋点
    [[SJLogBridge shared] setUt:^(NSString *event, NSDictionary *extra, NSDictionary *config) {
        if (event) {
            [SJLog d:event extra:[SJJsonHelper toJsonString:extra] tag:@"sijia_base_kit" tag1:@"ut" tag2:@"" tag3:@""];
        }
    }];
}

#pragma mark - Crash

+ (void)setupCrash {
    [[SJCrashBridge shared] setCrash:^(NSString * _Nullable exception, NSString * _Nullable stack) {
        NSLog(@"[FCrash] --------------------------------------------------- \n%@ \n%@", exception, stack);
        
        BOOL report = YES;
#if DEBUG
        report = NO;
#endif
        if (report) {
            // 上报
            if (exception == nil || [exception isKindOfClass:[NSNull class]]) {
                return;
            }
            if (stack == nil || [stack isKindOfClass:[NSNull class]]) {
                stack = @"";
            }
            NSDictionary *extraInfo = @{@"crash_message": exception, @"crash_detail": stack};
            //[Bugly reportExceptionWithCategory:5 name:exception reason:@" " callStack:[stack componentsSeparatedByString:@""] extraInfo:extraInfo terminateApp:NO];
            
            // 埋点
            // [[WhaleAnalysisSDK sharedInstance] track:@"flutter_crash" eventVariables:nil];
            
            // SLS
            [SJLog e:@"FlutterCrash" dict:extraInfo tag:@"Flutter" tag1:nil tag2:nil tag3:nil];
        }
    }];
}

#pragma mark - FileStorage

+ (void)setupFileStorage {
    [[SJFileStorageManager shared] initModuleConfig];
}

#pragma mark - Network

+ (void)setupNetwork {
    [[SJNetworkBridge shared] setRequest:^(SJNetworkRequestDO * _Nonnull requestDO, SJNetworkResponseBlock  _Nonnull responseBlock) {
        responseBlock([SJNetworkResponseDO error:@"abc"]);
    }];
    [[SJNetworkBridge shared] setCancelRequestId:^(NSString * _Nonnull requestId) {
        
    }];
    [[SJNetworkBridge shared] setIsAvailable:^BOOL{
        return [[SJNetworkReachability shared] isAvailable];
    }];
    [[SJNetworkBridge shared] setNetworkState:^NSInteger{
        return [[SJNetworkReachability shared] networkState];
    }];
}

#pragma mark - PlatformInfo

+ (void)setupPlatformInfo {
    SJPlatformInfoBridge *bridge = [SJPlatformInfoBridge shared];
    [bridge setGetPlatformInfo:^NSDictionary * _Nonnull{
        return @{
            @"isDebug": @([SJPlatformInfo isDebug]),
            @"sessionId": [SJDeviceInfo sessionId] ?: @"",
            @"deviceId": [SJDeviceInfo deviceId] ?: @"",
            @"deviceBrand": @"Apple",
            @"deviceModel": [SJDeviceModel modelName] ?: @"",
            @"systemName": [[UIDevice currentDevice] systemName],
            @"systemVersion": [[UIDevice currentDevice] systemVersion],
            @"appId": [SJPlatformInfo appId] ?: @"",
            @"appName": [SJPlatformInfo appName] ?: @"",
            @"appVersionName": [SJPlatformInfo appVersionName] ?: @"",
            @"appVersionCode": @([SJPlatformInfo appVersionCode]),
            @"flutterVersion": [SJPlatformInfo flutterVersion] ?: @"",
            @"channel": [SJPlatformInfo channel] ?: @"",
            @"serverEnv": [SJPlatformInfo serverEnv] ?: @"",
            @"appBuildUser": [SJPlatformInfo appBuildUser] ?: @"",
            @"appBuildBranch": [SJPlatformInfo appBuildBranch] ?: @"",
            @"appBuildTime": [SJPlatformInfo appBuildTime] ?: @"",
            @"idfv": [SJDeviceInfo idfv] ?: @"",
        };
    }];
    [bridge setGetDeviceInfo:^NSDictionary * _Nonnull{
        return @{
            @"deviceBrand": @"Apple",
            @"deviceModel": [SJDeviceModel modelName] ?: @"",
            @"systemName": [[UIDevice currentDevice] systemName],
            @"systemVersion": [[UIDevice currentDevice] systemVersion],
            @"idfv": [SJDeviceInfo idfv] ?: @"",
        };
    }];
    [bridge setGetUserInfo:^NSDictionary * _Nonnull{
        return [SJUserInfo toMap] ?: @{};
    }];
    [bridge setUpdateUserInfo:^(NSDictionary *info) {
        if (![info isKindOfClass:[NSDictionary class]]) {
            return;
        }
        [SJUserInfo update:@{@"userInfo": info}];
    }];
}

@end
