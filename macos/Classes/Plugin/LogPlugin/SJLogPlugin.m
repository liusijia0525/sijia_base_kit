//
//  SJLogPlugin.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import "SJLogPlugin.h"
#import "SJLogBridge.h"

@interface SJLogPlugin()

@end

@implementation SJLogPlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJLogPlugin *plugin = [[SJLogPlugin alloc] initWithRegistrar:registrar];
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
}

#pragma mark - 实例

- (void)dealloc {

}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar methodName:@"com.sijia.flutter/LogMethodChannel"];
    if (self) {
        
    }
    return self;
}

#pragma mark - Flutter call

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if ([@"nativeLog" isEqualToString:call.method]) {
        NSDictionary *arguments = call.arguments;
        if (arguments && [arguments isKindOfClass:[NSDictionary class]]) {
            //
            SJLogDO *log = [[SJLogDO alloc] init];
            [log setValuesForKeysWithDictionary:arguments];
            
            //
            if ([SJLogBridge shared].log) {
                [SJLogBridge shared].log(log);
            } else {
                NSLog(@"WIFlutterLogPlugin:: %@", [log description]);
            }
        } else {
            NSLog(@"WIFlutterLogPlugin:: call.arguments is nil");
        }
        
        result(@(YES));
    } else if ([@"nativeUserTrack" isEqualToString:call.method]) {
        NSString *event = [SJArgumentParser getStringFromArgs:call.arguments key:@"event"];
        NSDictionary *extra = [SJArgumentParser getDictionaryFromArgs:call.arguments key:@"extra"];
        NSDictionary *config = [SJArgumentParser getDictionaryFromArgs:call.arguments key:@"config"];
        if ([SJLogBridge shared].ut) {
            [SJLogBridge shared].ut(event, extra, config);
        }
        
        result(@(YES));
    } else {
        result(FlutterMethodNotImplemented);
    }
}

@end
