//
//  SJPlatformInfoUtils.m
//  sijia_base_kit
//
//  Created by Sijia on 2026/11/21.
//

#import "SJPlatformInfoUtils.h"
#import "SJLogUtils.h"

@interface SJPlatformInfoUtils()

@property (nonatomic, strong) NSPointerArray *delegateList;
@property (nonatomic, assign) BOOL dispatchingAppState;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *pendingAppStates;

// nil 表示宿主尚未传入状态
@property (nonatomic, strong, nullable) NSNumber *appInBackground;

@end

@implementation SJPlatformInfoUtils

+ (instancetype)shared {
    static SJPlatformInfoUtils *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _delegateList = [NSPointerArray weakObjectsPointerArray];
        _dispatchingAppState = NO;
        _pendingAppStates = [NSMutableArray array];
        _appInBackground = nil;
    }
    return self;
}

#pragma mark - Plugin Delegate

- (void)addPluginDelegate:(id<SJPlatformInfoPluginDelegate>)delegate {
    [SJMainThread sync:^{
        if (!delegate) {
            return;
        }
        [self.delegateList compact];
        for (id existing in self.delegateList.allObjects) {
            if (existing == delegate) {
                return;
            }
        }
        [self.delegateList addPointer:(__bridge void *)delegate];
        NSNumber *inBackground = self.appInBackground;
        if (inBackground != nil) {
            [self sendAppInBackground:inBackground.boolValue toDelegate:delegate];
        }
    }];
}

#pragma mark - <SJPlatformInfoPluginDelegate>

- (void)appEnterBackground {
    [self updateAppInBackground:YES];
}

- (void)appEnterForeground {
    [self updateAppInBackground:NO];
}

- (void)updateAppInBackground:(BOOL)inBackground {
    [SJMainThread sync:^{
        NSNumber *current = self.appInBackground;
        if (current != nil && current.boolValue == inBackground) {
            return;
        }
        self.appInBackground = @(inBackground);
        // 固定每次状态变化的接收者
        [self.delegateList compact];
        [self.pendingAppStates addObject:@{
            @"background": @(inBackground),
            @"delegates": self.delegateList.allObjects,
        }];
        if (self.dispatchingAppState) {
            return;
        }
        self.dispatchingAppState = YES;
        @try {
            // 回调重入产生的真实状态变化按顺序派发，避免旧状态覆盖后续状态。
            while (self.pendingAppStates.count > 0) {
                NSDictionary *state = self.pendingAppStates.firstObject;
                [self.pendingAppStates removeObjectAtIndex:0];
                BOOL background = [state[@"background"] boolValue];
                NSArray *delegates = state[@"delegates"];
                if (delegates.count > 1) {
                    [SJLogUtils logD:[NSString stringWithFormat:@"delegateList.count=%@", @(delegates.count)] extra:nil tag:@"SJPlatformInfoUtils" tag1:background ? @"appEnterBackground" : @"appEnterForeground" tag2:@"" tag3:@""];
                }
                for (id<SJPlatformInfoPluginDelegate> delegate in delegates) {
                    [self sendAppInBackground:background toDelegate:delegate];
                }
            }
        } @finally {
            self.dispatchingAppState = NO;
            [self.pendingAppStates removeAllObjects];
        }
    }];
}

- (void)sendAppInBackground:(BOOL)inBackground toDelegate:(id<SJPlatformInfoPluginDelegate>)delegate {
    if (inBackground) {
        if ([delegate respondsToSelector:@selector(appEnterBackground)]) {
            [delegate appEnterBackground];
        }
    } else {
        if ([delegate respondsToSelector:@selector(appEnterForeground)]) {
            [delegate appEnterForeground];
        }
    }
}

@end
