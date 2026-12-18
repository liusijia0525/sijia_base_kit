//
//  SJPlatformInfoUtils.m
//  sijia_base_kit
//

#import "SJPlatformInfoUtils.h"
#import <AppKit/AppKit.h>

@interface SJPlatformInfoUtils ()

@property (nonatomic, strong) NSPointerArray *delegateList;
@property (nonatomic) BOOL dispatchingAppState;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *pendingAppStates;
@property (nonatomic) BOOL observingApplication;
@property (nonatomic) BOOL hasBackgroundState;
@property (nonatomic) BOOL inBackground;

@end

@implementation SJPlatformInfoUtils

+ (instancetype)shared {
    static SJPlatformInfoUtils *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _delegateList = [NSPointerArray weakObjectsPointerArray];
        _pendingAppStates = [NSMutableArray array];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

#pragma mark - Plugin Delegate

- (void)addPluginDelegate:(id<SJPlatformInfoPluginDelegate>)delegate {
    [SJMainThread sync:^{
        if (!delegate || [self containsPluginDelegate:delegate]) return;
        [self observeApplicationNotifications];
        // 先刷新已有引擎，后加入新插件，使新插件只收到一次最近的状态。
        [self updateApplicationVisibility];
        // 刷新状态会调用宿主；宿主重入注册时仍按对象身份去重。
        if ([self containsPluginDelegate:delegate]) return;
        [self.delegateList addPointer:(__bridge void *)delegate];
        [self sendAppInBackground:self.inBackground toDelegate:delegate];
    }];
}

- (BOOL)containsPluginDelegate:(id<SJPlatformInfoPluginDelegate>)delegate {
    [self.delegateList compact];
    for (id existing in self.delegateList.allObjects) {
        if (existing == delegate) return YES;
    }
    return NO;
}

#pragma mark - AppKit

- (void)observeApplicationNotifications {
    if (self.observingApplication) {
        return;
    }
    // 在调用方的主线程块里注册，不能在 shared 的 dispatch_once 中等待主队列。
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    NSArray<NSNotificationName> *names = @[
        NSApplicationDidFinishLaunchingNotification,
        NSApplicationDidHideNotification,
        NSApplicationDidUnhideNotification,
        NSApplicationDidChangeOcclusionStateNotification,
    ];
    for (NSNotificationName name in names) {
        // AppKit may post hide/unhide and occlusion notifications with a
        // window or a nil object even though they describe NSApp visibility.
        // Read the shared application state in the handler instead of
        // filtering the notification object here.
        [center addObserver:self selector:@selector(onApplicationVisibilityChanged:) name:name object:nil];
    }
    self.observingApplication = YES;
}

- (void)onApplicationVisibilityChanged:(NSNotification *)notification {
    [SJMainThread sync:^{
        // AppKit's hide/unhide notifications are authoritative transitions.
        // The occlusion state can still describe the old window state while
        // the notification is being delivered, so do not recompute it here.
        if ([notification.name isEqualToString:NSApplicationDidHideNotification]) {
            [self updateInBackground:YES];
            return;
        }
        if ([notification.name isEqualToString:NSApplicationDidUnhideNotification]) {
            [self updateInBackground:NO];
            return;
        }
        if ([notification.name isEqualToString:NSApplicationDidChangeOcclusionStateNotification]) {
            // AppKit can deliver an occlusion notification with the previous
            // state while hide/unhide is still being committed. Read it on
            // the next run-loop turn so a stale state cannot produce a second
            // background/foreground transition.
            dispatch_async(dispatch_get_main_queue(), ^{
                [self updateApplicationVisibility];
            });
            return;
        }
        [self updateApplicationVisibility];
    }];
}

- (void)updateApplicationVisibility {
    NSApplication *application = [NSApplication sharedApplication];
    // macOS 允许窗口可见但应用失焦，不能用 isActive 判断后台。
    // AppKit 汇总所有自有窗口的可见性：隐藏、全部最小化或完全遮挡时暂停。
    BOOL visible = (application.occlusionState & NSApplicationOcclusionStateVisible) != 0;
    [self updateInBackground:application.isHidden || !visible];
}

#pragma mark - <SJPlatformInfoPluginDelegate>

- (void)appEnterBackground {
    [SJMainThread sync:^{
        [self updateInBackground:YES];
    }];
}

- (void)appEnterForeground {
    [SJMainThread sync:^{
        [self updateInBackground:NO];
    }];
}

- (void)updateInBackground:(BOOL)inBackground {
    if (self.hasBackgroundState && self.inBackground == inBackground) return;
    self.inBackground = inBackground;
    self.hasBackgroundState = YES;
    [self.delegateList compact];
    // 固定每次变化的接收者；回调重入产生的新状态按顺序分发。
    [self.pendingAppStates addObject:@{
        @"background": @(inBackground),
        @"delegates": self.delegateList.allObjects,
    }];
    if (self.dispatchingAppState) return;
    self.dispatchingAppState = YES;
    @try {
        while (self.pendingAppStates.count > 0) {
            NSDictionary *state = self.pendingAppStates.firstObject;
            [self.pendingAppStates removeObjectAtIndex:0];
            for (id<SJPlatformInfoPluginDelegate> delegate in state[@"delegates"]) {
                [self sendAppInBackground:[state[@"background"] boolValue] toDelegate:delegate];
            }
        }
    } @finally {
        self.dispatchingAppState = NO;
        [self.pendingAppStates removeAllObjects];
    }
}

- (void)sendAppInBackground:(BOOL)inBackground toDelegate:(id<SJPlatformInfoPluginDelegate>)delegate {
    if (inBackground) {
        if ([delegate respondsToSelector:@selector(appEnterBackground)]) [delegate appEnterBackground];
    } else {
        if ([delegate respondsToSelector:@selector(appEnterForeground)]) [delegate appEnterForeground];
    }
}

@end
