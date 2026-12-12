//
//  SJNetworkUtils.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/06.
//

#import <Foundation/Foundation.h>
#import "SJNetworkPlugin.h"

NS_ASSUME_NONNULL_BEGIN

@interface SJNetworkUtils : NSObject <SJNetworkPluginDelegate>

// Instance
+ (instancetype _Nonnull)shared;

// Plugin（弱引用）
- (void)addPluginDelegate:(id<SJNetworkPluginDelegate> _Nonnull)delegate;

@end

NS_ASSUME_NONNULL_END
