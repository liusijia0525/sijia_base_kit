//
//  SJNetworkPlugin.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import "SJNetworkPlugin.h"
#import "SJNetworkBridge.h"
#import "SJNetworkUtils.h"

@interface SJNetworkPlugin()

@property (nonatomic, strong, readonly) NSString *pluginId;

@end

@implementation SJNetworkPlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    SJNetworkPlugin *plugin = [[SJNetworkPlugin alloc] initWithRegistrar:registrar];
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
}

#pragma mark - 实例

- (void)dealloc {

}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar methodName:@"com.sijia.flutter/NetworkMethodChannel"];
    if (self) {
        _pluginId = [[NSUUID UUID] UUIDString];
        [[SJNetworkUtils shared] addPluginDelegate:self];
    }
    return self;
}

#pragma mark - <SJNetworkPluginDelegate>

- (void)onNetworkChanged:(BOOL)isAvailable networkState:(NSInteger)networkState {
    [self invokeMethod:@"onNetworkChanged" arguments:@{@"isAvailable":@(isAvailable), @"networkState":@(networkState)}];
}

#pragma mark - Flutter call

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if ([@"request" isEqualToString:call.method]) {
        NSDictionary *arguments = call.arguments;
        if (arguments && [arguments isKindOfClass:[NSDictionary class]]) {
            if ([SJNetworkBridge shared].request) {
                SJNetworkRequestDO *requestDO = [[SJNetworkRequestDO alloc] init];
                [requestDO setValuesForKeysWithDictionary:arguments];
                if (requestDO.requestId) {
                    requestDO.requestId = [NSString stringWithFormat:@"%@_%@", self.pluginId, requestDO.requestId];
                }
                [SJNetworkBridge shared].request(requestDO, ^(SJNetworkResponseDO *responseDO) {
                    if (responseDO == nil) {
                        NSLog(@"SJNetworkPlugin:: request: responseDO is nil");
                        responseDO = [SJNetworkResponseDO error:@"responseDO is nil"];
                    }
                    
                    result(responseDO.toDictionary);
                });
            } else {
                NSLog(@"SJNetworkPlugin:: request: [SJNetworkBridge shared].request is nil");
                SJNetworkResponseDO *responseDO = [SJNetworkResponseDO error:@"[SJNetworkBridge shared].request is nil"];
                result(responseDO.toDictionary);
            }
        } else {
            NSLog(@"SJNetworkPlugin:: request: call.arguments is nil");
            SJNetworkResponseDO *responseDO = [SJNetworkResponseDO error:@"call.arguments is nil"];
            result(responseDO.toDictionary);
        }
    } else if ([@"cancelRequestId" isEqualToString:call.method]) {
        NSDictionary *arguments = call.arguments;
        if (arguments && [arguments isKindOfClass:[NSDictionary class]]) {
            if ([SJNetworkBridge shared].cancelRequestId) {
                NSString *requestId = arguments[@"requestId"];
                if (requestId && requestId.length > 0) {
                    requestId = [NSString stringWithFormat:@"%@_%@", self.pluginId, requestId];
                    [SJNetworkBridge shared].cancelRequestId(requestId);
                } else {
                    NSLog(@"SJNetworkPlugin:: cancelRequestId: requestId is nil");
                }
            } else {
                NSLog(@"SJNetworkPlugin:: cancelRequestId: [SJNetworkBridge shared].cancelRequestId is nil");
            }
        } else {
            NSLog(@"SJNetworkPlugin:: cancelRequestId: call.arguments is nil");
        }
        result(@(YES));
    } else if ([@"isAvailable" isEqualToString:call.method]) {
        if ([SJNetworkBridge shared].isAvailable) {
            BOOL isAvailable = [SJNetworkBridge shared].isAvailable();
            result(@(isAvailable));
        } else {
            result(@(YES));
        }
    } else if ([@"networkState" isEqualToString:call.method]) {
        if ([SJNetworkBridge shared].networkState) {
            NSUInteger networkState = [SJNetworkBridge shared].networkState();
            result(@(networkState));
        } else {
            result(@(-1));
        }
    } else {
        result(FlutterMethodNotImplemented);
    }
}

@end
