//
//  SJMainThread.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/22.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SJMainThread : NSObject

/// 主线程立即执行；其他线程异步投递到主队列，不等待执行完成。
+ (void)run:(dispatch_block_t)block;

/// 主线程立即执行；其他线程同步投递到主队列，等待执行完成。
+ (void)sync:(dispatch_block_t)block;

@end

NS_ASSUME_NONNULL_END
