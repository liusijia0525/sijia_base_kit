//
//  SJCrashBridge.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/11/30.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^SJCrashBlock)(NSString * _Nullable exception, NSString * _Nullable stack);

@interface SJCrashBridge : NSObject

@property (nonatomic, copy) SJCrashBlock crash;

+ (instancetype)shared;

@end

NS_ASSUME_NONNULL_END
