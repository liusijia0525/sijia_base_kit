//
//  SJNetworkPlugin.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import <Foundation/Foundation.h>
#import "SJFlutterPlugin.h"

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Delegate

@protocol SJNetworkPluginDelegate <NSObject>

- (void)onNetworkChanged:(BOOL)isAvailable networkState:(NSInteger)networkState;

@end

#pragma mark - Plugin

@interface SJNetworkPlugin : SJFlutterPlugin <SJNetworkPluginDelegate>

@end

NS_ASSUME_NONNULL_END
