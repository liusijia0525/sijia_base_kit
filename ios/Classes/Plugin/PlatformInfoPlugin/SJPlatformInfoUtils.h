//
//  SJPlatformInfoUtils.h
//  sijia_base_kit
//
//  Created by Sijia on 2026/11/21.
//

#import <Foundation/Foundation.h>
#import "SJPlatformInfoPlugin.h"

NS_ASSUME_NONNULL_BEGIN

@interface SJPlatformInfoUtils : NSObject <SJPlatformInfoPluginDelegate>

// Instance
+ (instancetype _Nonnull)shared;

// Plugin（弱引用，按对象身份去重）；注册后同步最近一次外部传入的前后台状态。
- (void)addPluginDelegate:(id<SJPlatformInfoPluginDelegate> _Nonnull)delegate;

@end

NS_ASSUME_NONNULL_END
