//
//  SJCachePlugin.m
//  sijia_base_kit
//
//  Created by Sijia on 2023/3/29.
//

#import "SJCachePlugin.h"
#import "SJCacheManager.h"

@interface SJCachePlugin()

@end

@implementation SJCachePlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJCachePlugin *plugin = [[SJCachePlugin alloc] initWithRegistrar:registrar];
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
}

#pragma mark - 实例

- (void)dealloc {
    
}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar methodName:@"com.sijia.flutter/CacheMethodChannel"];
    if (self) {
        
    }
    return self;
}

#pragma mark - Flutter call

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if ([@"memory_read" isEqualToString:call.method]) {
        NSDictionary *arguments = call.arguments;
        if (arguments && [arguments isKindOfClass:[NSDictionary class]]) {
            NSString *key = arguments[@"key"];
            if (key && key.length > 0) {
                NSObject *data = [SJCacheManager shared].caches[key];
                result(data);
                return;
            } else {
                NSLog(@"SJCachePlugin:: %@: key is nil", call.method);
            }
        } else {
            NSLog(@"SJCachePlugin:: %@: call.arguments is nil", call.method);
        }
        result(nil);
    } else if ([@"memory_save" isEqualToString:call.method]) {
        NSDictionary *arguments = call.arguments;
        if (arguments && [arguments isKindOfClass:[NSDictionary class]]) {
            NSString *key = arguments[@"key"];
            NSObject *data = arguments[@"data"];
            if (key && key.length > 0) {
                if (data) {
                    [SJCacheManager shared].caches[key] = data;
                    result(@(YES));
                    return;
                } else {
                    NSLog(@"SJCachePlugin:: %@: data is nil", call.method);
                }
            } else {
                NSLog(@"SJCachePlugin:: %@: key is nil", call.method);
            }
        } else {
            NSLog(@"SJCachePlugin:: %@: call.arguments is nil", call.method);
        }
        result(@(NO));
    } else if ([@"memory_remove" isEqualToString:call.method]) {
        NSDictionary *arguments = call.arguments;
        if (arguments && [arguments isKindOfClass:[NSDictionary class]]) {
            NSString *key = arguments[@"key"];
            if (key && key.length > 0) {
                [[SJCacheManager shared].caches removeObjectForKey:key];
                result(@(YES));
                return;
            } else {
                NSLog(@"SJCachePlugin:: %@: key is nil", call.method);
            }
        } else {
            NSLog(@"SJCachePlugin:: %@: call.arguments is nil", call.method);
        }
        result(@(NO));
    } else {
        result(FlutterMethodNotImplemented);
    }
}

@end

