//
//  SJPlatformInfoUtils.h
//  sijia_base_kit
//

#import <Foundation/Foundation.h>
#import "SJPlatformInfoPlugin.h"

NS_ASSUME_NONNULL_BEGIN

/// App 级可见状态，供各 Flutter 引擎共享；不持有插件或引擎。
@interface SJPlatformInfoUtils : NSObject <SJPlatformInfoPluginDelegate>

+ (instancetype)shared;

/// 弱引用保存；新插件立即收到当前状态，Dart 尚未监听时由插件缓存事件。
- (void)addPluginDelegate:(id<SJPlatformInfoPluginDelegate>)delegate;

@end

NS_ASSUME_NONNULL_END
