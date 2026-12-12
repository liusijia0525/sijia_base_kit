//
//  SJNotificationPlugin.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import <Foundation/Foundation.h>
#import "SJFlutterPlugin.h"

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Delegate

@protocol SJNotificationPluginDelegate <NSObject>

- (void)sendNotification:(NSString * _Nonnull)name info:(NSDictionary * _Nullable)info;

@end

#pragma mark - Plugin

@interface SJNotificationPlugin : SJFlutterPlugin <SJNotificationPluginDelegate>

@end

NS_ASSUME_NONNULL_END
