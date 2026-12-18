//
//  AirTransferPlugin.m
//  sijia_base_kit
//
//  Created by Sijia on 2026/10/14.
//

#import "AirTransferPlugin.h"
#import "UDPBroadcastReceiver.h"
#import "SJArgumentParser.h"
#import "SJLogUtils.h"

static NSString * const AirTransferLogTag = @"AirTransfer";

@interface AirTransferPlugin ()

// 本引擎只持有订阅入口；票据、共享监听和异步等待均由接收器管理。
@property (nonatomic, strong) UDPBroadcastSubscription *subscription;

@end

@implementation AirTransferPlugin

#pragma mark - 生命周期

/** 注册当前引擎的方法通道，并在引擎退出时关闭订阅入口。 */
+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    AirTransferPlugin *plugin = [[AirTransferPlugin alloc] initWithRegistrar:registrar];
    [registrar addMethodCallDelegate:plugin channel:plugin.methodChannel];
    // Flutter 只会向已发布的插件实例发送 detachFromEngineForRegistrar:。
    [registrar publish:plugin];
}

/** 建立 Flutter 通道，并向共享接收器申请本引擎的订阅入口。 */
- (instancetype)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    self = [super initWithRegistrar:registrar methodName:@"com.sijia.flutter/AirTransferMethodChannel"];
    if (self) {
        _subscription = [[UDPBroadcastReceiver shared] createSubscription];
    }
    return self;
}

/** 没有走到引擎退出回调时，在这里补上订阅清理。 */
- (void)dealloc {
    [_subscription close];
}

/** 退出时只关闭本引擎的订阅入口，剩余订阅由接收器统一处理。 */
- (void)detachFromEngineForRegistrar:(NSObject<FlutterPluginRegistrar> *)__unused registrar {
    [self.methodChannel setMethodCallHandler:nil];
    [self.subscription close];
}

#pragma mark - 方法调用

/** 只负责 Flutter 参数和结果转换，UDP 启停及订阅生命周期交给接收器。 */
- (void)handleMethodCall:(FlutterMethodCall *)call result:(FlutterResult)result {
    if ([@"startBroadcastReceiver" isEqualToString:call.method]) {
        [SJLogUtils logD:@"startBroadcastReceiver" extra:nil tag:AirTransferLogTag];
        [self.subscription startWithCompletion:^(NSInteger ticket, BOOL started) {
            // 接收器在主线程回调，插件只编码 Flutter 所需的票据和绑定结果。
            @try {
                result(@{
                    @"ticket": @(ticket),
                    @"started": @(started),
                });
            } @catch (NSException *exception) {
                [SJLogUtils logE:@"startBroadcastReceiver 返回结果失败" extra:exception.reason tag:AirTransferLogTag];
            }
        }];
        return;
    }
    if ([@"stopBroadcastReceiver" isEqualToString:call.method]) {
        NSInteger ticket = [SJArgumentParser getIntegerFromArgs:call.arguments key:@"ticket" value:0];
        [SJLogUtils logD:@"stopBroadcastReceiver" extra:@(ticket).stringValue tag:AirTransferLogTag];
        result(@([self.subscription stopWithTicket:ticket]));
        return;
    }
    result(FlutterMethodNotImplemented);
}

@end
