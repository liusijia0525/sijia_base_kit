//
//  SJNotificationPlugin.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import "SJNotificationPlugin.h"
#import "SJNotificationUtils.h"

@interface SJNotificationPlugin()

@end

@implementation SJNotificationPlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJNotificationPlugin *plugin = [[SJNotificationPlugin alloc] initWithRegistrar:registrar];
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
}

#pragma mark - 实例

- (void)dealloc {

}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar 
                         methodName:@"com.sijia.flutter/NotificationMethodChannel"
                          eventName:@"com.sijia.flutter/NotificationEventChannel"];
    if (self) {
        [[SJNotificationUtils shared] addPluginDelegate:self];
    }
    return self;
}

#pragma mark - <SJNotificationPluginDelegate>

- (void)sendNotification:(NSString *)name info:(NSDictionary *)info {
    [self sendEventToFlutter:name info:info];
}

#pragma mark - Flutter call

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if ([@"sendNotification" isEqualToString:call.method]) {
        NSLog(@"SJNotificationPlugin:: method=%@, arguments=%@", call.method, call.arguments);
        
        // Notification
        NSString *name = [SJArgumentParser getStringFromArgs:call.arguments key:@"name" value:@""];
        NSDictionary *info = [SJArgumentParser getDictionaryFromArgs:call.arguments key:@"info"];

        // Send to Flutter
        [[SJNotificationUtils shared] sendNotification:name info:info];
        
        // Result
        result(@(YES));
    } else {
        NSLog(@"SJNotificationPlugin:: method(%@) is not implement.", call.method);
        result(FlutterMethodNotImplemented);
    }
}

@end

