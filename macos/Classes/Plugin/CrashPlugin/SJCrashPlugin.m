//
//  SJCrashPlugin.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/11/30.
//

#import "SJCrashPlugin.h"
#import "SJCrashBridge.h"

@interface SJCrashPlugin()

@end

@implementation SJCrashPlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJCrashPlugin *plugin = [[SJCrashPlugin alloc] initWithRegistrar:registrar];
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
}

#pragma mark - 实例

- (void)dealloc {

}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar methodName:@"com.sijia.flutter/CrashMethodChannel"];
    if (self) {
        
    }
    return self;
}

#pragma mark - Flutter call

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if ([@"post" isEqualToString:call.method]) {
        NSDictionary *arguments = call.arguments;
        if (arguments && [arguments isKindOfClass:[NSDictionary class]]) {
            NSString *exception = arguments[@"exception"];
            NSString *stack = arguments[@"stack"];
            
            //
            if ([SJCrashBridge shared].crash) {
                [SJCrashBridge shared].crash(exception, stack);
            } else {
                NSLog(@"SJCrashPlugin:: exception: \n%@", exception);
                NSLog(@"SJCrashPlugin:: stack: \n%@", stack);
            }
        } else {
            NSLog(@"SJCrashPlugin:: call.arguments is nil");
        }
        result(@(YES));
    } else {
        result(FlutterMethodNotImplemented);
    }
}

@end
