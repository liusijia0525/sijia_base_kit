//
//  SJPlatformInfoPlugin.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import "SJPlatformInfoPlugin.h"
#import "SJPlatformInfoBridge.h"
#import "SJPlatformInfoUtils.h"

@interface SJPlatformInfoPlugin()

@end

@implementation SJPlatformInfoPlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJPlatformInfoPlugin *plugin = [[SJPlatformInfoPlugin alloc] initWithRegistrar:registrar];
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
}

#pragma mark - 实例

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar
                         methodName:@"com.sijia.flutter/PlatformInfoMethodChannel"
                          eventName:@"com.sijia.flutter/PlatformInfoEventChannel"];
    if (self) {
        [[SJPlatformInfoUtils shared] addPluginDelegate:self];
    }
    return self;
}

#pragma mark - <SJPlatformInfoPluginDelegate>

- (void)appEnterBackground {
    [self sendEventToFlutter:@"onEnterBackground" info:nil];
}

- (void)appEnterForeground {
    [self sendEventToFlutter:@"onEnterForeground" info:nil];
}

#pragma mark - Flutter call

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if ([@"xxx" isEqualToString:call.method]) {
        result(@(YES));
    } else if ([@"getPlatformInfo" isEqualToString:call.method]) {
        if ([SJPlatformInfoBridge shared].getPlatformInfo != nil) {
            NSDictionary *info = [SJPlatformInfoBridge shared].getPlatformInfo();
            result(info);
        } else {
            result(@{});
        }
    } else if ([@"getDeviceInfo" isEqualToString:call.method]) {
        if ([SJPlatformInfoBridge shared].getDeviceInfo != nil) {
            NSDictionary *info = [SJPlatformInfoBridge shared].getDeviceInfo();
            result(info);
        } else {
            result(@{});
        }
    } else if ([@"getUserInfo" isEqualToString:call.method]) {
        if ([SJPlatformInfoBridge shared].getUserInfo != nil) {
            NSDictionary *info = [SJPlatformInfoBridge shared].getUserInfo();
            result(info);
        } else {
            result(@{});
        }
    } else if ([@"updateUserInfo" isEqualToString:call.method]) {
        if ([SJPlatformInfoBridge shared].updateUserInfo != nil) {
            NSDictionary *arguments = call.arguments;
            if (arguments && [arguments isKindOfClass:[NSDictionary class]]) {
                [SJPlatformInfoBridge shared].updateUserInfo(arguments);
                result(@(YES));
                return;
            }
        }
        result(@(NO));
    } else {
        NSLog(@"SJPlatformInfoPlugin:: method(%@) is not implement.", call.method);
        result(FlutterMethodNotImplemented);
    }
}

@end
