//
//  SJFlutterPluginHelper.m
//  App4iOS
//
//  Created by Sijia on 2022/10/11.
//

#import "SJFlutterPluginHelper.h"
#import <sijia_base_kit/SJNetworkUtils.h>
#import <sijia_base_kit/SJNotificationUtils.h>
#import <sijia_base_kit/SJPlatformInfoUtils.h>

@interface SJFlutterPluginHelper()

@property (nonatomic, strong) NSPointerArray *plugins;

@end

@implementation SJFlutterPluginHelper

#pragma mark - 网络发生变化 (0:异常, 1:未知, 2:WiFi, 3:蜂窝)

+ (void)onNetworkChanged:(BOOL)isAvailable networkState:(NSInteger)networkState {
    [[SJNetworkUtils shared] onNetworkChanged:isAvailable networkState:networkState];
}

#pragma mark - 向 Flutter 发生通知

+ (void)sendNotification:(NSString * _Nonnull)name info:(NSDictionary * _Nullable)info {
    [[SJNotificationUtils shared] sendNotification:name info:info];
}

#pragma mark - App进入后台

+ (void)appEnterBackground {
    [[SJPlatformInfoUtils shared] appEnterBackground];
}

#pragma mark - App恢复前台

+ (void)appEnterForeground {
    [[SJPlatformInfoUtils shared] appEnterForeground];
}

#pragma mark - Instance

+ (instancetype _Nonnull)shared {
    static SJFlutterPluginHelper *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

#pragma mark - Init

- (instancetype)init {
    self = [super init];
    if (self) {
        _plugins = [NSPointerArray weakObjectsPointerArray];
    }
    return self;
}

#pragma mark - Plugins

- (void)addFlutterPlugin:(id<FlutterPlugin> _Nonnull)plugin {
    if (plugin == nil) {
        return;
    }

    @synchronized (self.plugins) {
        [self.plugins addPointer:(__bridge void *)plugin];
    }
}

- (NSArray<FlutterPlugin> * _Nonnull)plugins:(NSString * _Nonnull)pluginKey {
    NSMutableArray<FlutterPlugin> *list = [NSMutableArray<FlutterPlugin> array];
    @synchronized (self.plugins) {
        for (NSUInteger i=0; i<self.plugins.count; i++) {
            void * pointer = [self.plugins pointerAtIndex:i];
            id<FlutterPlugin> plugin = (__bridge id<FlutterPlugin>)(pointer);
            if (plugin && [pluginKey isEqualToString:NSStringFromClass([plugin class])]) {
                [list addObject:plugin];
            }
        }
    }
    return list;
}

@end
