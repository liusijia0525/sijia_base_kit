//
//  UDPBroadcastReceiver.h
//  sijia_base_kit
//
//  Created by Sijia on 2026/10/14.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class UDPBroadcastSubscription;

/** 端口绑定结束后在主线程返回票据和启动结果；票据只属于创建它的订阅入口。 */
typedef void (^UDPBroadcastStartCompletion)(NSInteger ticket, BOOL started);

/** 接收 AirTransfer 的 IPv4 UDP 广播，统一管理多调用方订阅及共享监听。 */
@interface UDPBroadcastReceiver : NSObject

/** 获取全局共享的接收器。 */
+ (instancetype)shared;

/** 为一个调用方创建独立订阅入口，关闭它不会影响其他调用方。 */
- (UDPBroadcastSubscription *)createSubscription;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

/** 一个调用方的 UDP 订阅入口。支持多次启动，并按票据分别停止。 */
@interface UDPBroadcastSubscription : NSObject

/**
 * 立即登记一张票据，异步等待端口绑定后在主线程回调一次。
 * 已关闭的入口不会启动监听，回调票据为 0，启动结果为 NO。
 */
- (void)startWithCompletion:(UDPBroadcastStartCompletion)completion;

/** 仅释放本入口的指定票据；票据已停止、绑定失败或属于其他入口时返回 NO。 */
- (BOOL)stopWithTicket:(NSInteger)ticket;

/** 释放本入口的全部票据并禁止再次启动，可以重复调用。 */
- (void)close;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
