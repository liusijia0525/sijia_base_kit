//
//  SJFlutterPluginHelper.h
//  App4iOS
//
//  Created by Sijia on 2022/10/11.
//

#import <Foundation/Foundation.h>
#import <Flutter/Flutter.h>

@interface SJFlutterPluginHelper : NSObject

#pragma mark - 网络发生变化 (0:异常, 1:未知, 2:WiFi, 3:蜂窝)
+ (void)onNetworkChanged:(BOOL)isAvailable networkState:(NSInteger)networkState;

#pragma mark - 向 Flutter 发生通知
+ (void)sendNotification:(NSString * _Nonnull)name info:(NSDictionary * _Nullable)info;

#pragma mark - App进入后台
+ (void)appEnterBackground;

#pragma mark - App恢复前台
+ (void)appEnterForeground;

#pragma mark - Instance
+ (instancetype _Nonnull)shared;

#pragma mark - Plugins
- (void)addFlutterPlugin:(id<FlutterPlugin> _Nonnull)plugin;
- (NSArray<FlutterPlugin> * _Nonnull)plugins:(NSString * _Nonnull)pluginKey;

@end
