#import "SJFlutterLifecycle.h"

static void SJCheckMainThread(void) {
    if (!NSThread.isMainThread) {
        @throw [NSException exceptionWithName:NSInternalInconsistencyException
                                       reason:@"SJFlutterLifecycle must be accessed on the main thread."
                                     userInfo:nil];
    }
}

static void SJRequireObject(id value, NSString *name) {
    if (!value) {
        @throw [NSException exceptionWithName:NSInvalidArgumentException
                                       reason:[NSString stringWithFormat:@"%@ must not be nil.", name]
                                     userInfo:nil];
    }
}

static void SJRemoveObservers(NSArray *observerTokens) {
    NSException *failure = nil;
    for (id token in observerTokens) {
        @try {
            [NSNotificationCenter.defaultCenter removeObserver:token];
        } @catch (NSException *exception) {
            if (!failure) failure = exception;
        }
    }
    if (failure) @throw failure;
}

static void SJCleanupAfterFailure(NSException *failure, dispatch_block_t cleanup) {
    @try {
        cleanup();
    } @catch (NSException *cleanupFailure) {
        NSLog(@"SJFlutterLifecycle cleanup failed after %@: %@", failure, cleanupFailure);
    }
}

@interface SJFlutterLifecycle ()

- (BOOL)isCurrentAppObservationForBinding:(nullable NSObject<FlutterPluginRegistrar> *)binding
                              engineToken:(NSObject *)engineToken
                         observationToken:(NSObject *)observationToken;
- (void)updateAppBackgroundStateForNotification:(nullable NSNotification *)notification
                                        binding:(nullable NSObject<FlutterPluginRegistrar> *)binding
                                    engineToken:(NSObject *)engineToken
                               observationToken:(NSObject *)observationToken;
- (BOOL)appInBackgroundForNotification:(nullable NSNotification *)notification;
- (void)clearEngineBinding;
- (void)clearViewControllerBinding;

@end

@implementation SJFlutterLifecycle {
    __weak NSObject<FlutterPluginRegistrar> *_engineBinding;
    NSObject *_engineBindingToken;
    __weak UIViewController *_pageViewController;
    SJAppBackgroundListener _appBackgroundListener;
    SJPageLifecycleListener _pageLifecycleListener;
    NSMutableArray *_appObserverTokens;
    NSObject *_appObservationToken;
    BOOL _appInBackground;
    BOOL _hasNotifiedAppBackgroundState;
}

- (instancetype)initWithAppBackgroundListener:(SJAppBackgroundListener)appBackgroundListener
                        pageLifecycleListener:(SJPageLifecycleListener)pageLifecycleListener {
    self = [super init];
    if (self) {
        _appBackgroundListener = [appBackgroundListener copy];
        _pageLifecycleListener = [pageLifecycleListener copy];
    }
    return self;
}

- (void)dealloc {
    // 通知块仅弱引用组件；遗漏显式解绑时仍能释放组件并移除观察者。
    @try {
        SJRemoveObservers(_appObserverTokens);
    } @catch (NSException *exception) {
        NSLog(@"SJFlutterLifecycle dealloc cleanup failed: %@", exception);
    }
}

#pragma mark - App lifecycle

- (void)addAppLifecycleObserver {
    SJCheckMainThread();
    NSObject<FlutterPluginRegistrar> *binding = _engineBinding;
    if (!binding || !_engineBindingToken || _appObservationToken) return;
    NSObject *engineToken = _engineBindingToken;
    NSObject *observationToken = [NSObject new];
    NSMutableArray *observerTokens = [NSMutableArray new];
    _appObservationToken = observationToken;
    _appObserverTokens = observerTokens;

    __weak SJFlutterLifecycle *weakSelf = self;
    __weak NSObject<FlutterPluginRegistrar> *weakBinding = binding;
    void (^observerBlock)(NSNotification *) = ^(NSNotification *notification) {
        if (NSThread.isMainThread) {
            [weakSelf updateAppBackgroundStateForNotification:notification
                                                     binding:weakBinding
                                                 engineToken:engineToken
                                            observationToken:observationToken];
        } else {
            // 非主线程通知在主队列读取最新状态，避免延迟通知覆盖较新的前台状态。
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf updateAppBackgroundStateForNotification:nil
                                                         binding:weakBinding
                                                     engineToken:engineToken
                                                observationToken:observationToken];
            });
        }
    };
    NSArray<NSNotificationName> *names = @[
        UIApplicationWillEnterForegroundNotification,
        UIApplicationDidEnterBackgroundNotification,
        UIApplicationDidBecomeActiveNotification,
        UISceneWillEnterForegroundNotification,
        UISceneDidEnterBackgroundNotification,
        UISceneDidActivateNotification,
        UISceneDidDisconnectNotification,
    ];
    @try {
        for (NSNotificationName name in names) {
            id observer = [NSNotificationCenter.defaultCenter addObserverForName:name
                                                                         object:nil
                                                                          queue:nil
                                                                     usingBlock:observerBlock];
            if (![self isCurrentAppObservationForBinding:binding engineToken:engineToken observationToken:observationToken]) {
                [NSNotificationCenter.defaultCenter removeObserver:observer];
                return;
            }
            [observerTokens addObject:observer];
        }
        [self updateAppBackgroundStateForNotification:nil
                                             binding:binding
                                         engineToken:engineToken
                                    observationToken:observationToken];
    } @catch (NSException *exception) {
        if ([self isCurrentAppObservationForBinding:binding engineToken:engineToken observationToken:observationToken]) {
            SJCleanupAfterFailure(exception, ^{ [self removeAppLifecycleObserver]; });
        }
        @throw;
    }
}

- (void)removeAppLifecycleObserver {
    SJCheckMainThread();
    NSArray *observerTokens = _appObserverTokens;
    _appObserverTokens = nil;
    _appObservationToken = nil;
    _hasNotifiedAppBackgroundState = NO;
    SJRemoveObservers(observerTokens);
}

- (BOOL)isCurrentAppObservationForBinding:(NSObject<FlutterPluginRegistrar> *)binding
                            engineToken:(NSObject *)engineToken
                       observationToken:(NSObject *)observationToken {
    return binding != nil && _engineBinding == binding && _engineBindingToken == engineToken
        && _appObservationToken == observationToken;
}

- (void)updateAppBackgroundStateForNotification:(NSNotification *)notification
                                       binding:(NSObject<FlutterPluginRegistrar> *)binding
                                   engineToken:(NSObject *)engineToken
                              observationToken:(NSObject *)observationToken {
    SJCheckMainThread();
    if (![self isCurrentAppObservationForBinding:binding engineToken:engineToken observationToken:observationToken]) return;
    BOOL background = [self appInBackgroundForNotification:notification];
    if (![self isCurrentAppObservationForBinding:binding engineToken:engineToken observationToken:observationToken]) return;
    BOOL shouldNotify = !_hasNotifiedAppBackgroundState || _appInBackground != background;
    _appInBackground = background;
    if (!shouldNotify || !_appBackgroundListener) return;
    _hasNotifiedAppBackgroundState = YES;
    @try {
        _appBackgroundListener(background);
    } @catch (NSException *exception) {
        NSLog(@"SJFlutterLifecycle App background listener failed: %@", exception);
    }
}

- (BOOL)appInBackgroundForNotification:(NSNotification *)notification {
    UIApplication *application = UIApplication.sharedApplication;
    NSNotificationName name = notification.name;
    if ([name isEqualToString:UIApplicationWillEnterForegroundNotification]
        || [name isEqualToString:UIApplicationDidBecomeActiveNotification]) return NO;
    if ([name isEqualToString:UIApplicationDidEnterBackgroundNotification]) return YES;

    id source = notification.object;
    BOOL sourceIsScene = [source isKindOfClass:UIScene.class];
    BOOL enteringForeground = sourceIsScene && ([name isEqualToString:UISceneWillEnterForegroundNotification]
                                               || [name isEqualToString:UISceneDidActivateNotification]);
    BOOL enteringBackground = sourceIsScene && [name isEqualToString:UISceneDidEnterBackgroundNotification];
    BOOL disconnecting = sourceIsScene && [name isEqualToString:UISceneDidDisconnectNotification];
    BOOL hasBackgroundScene = NO;
    for (UIScene *scene in application.connectedScenes) {
        if (scene == source && disconnecting) continue;
        UISceneActivationState state = scene.activationState;
        if (scene == source && enteringForeground) state = UISceneActivationStateForegroundInactive;
        if (scene == source && enteringBackground) state = UISceneActivationStateBackground;
        if (state == UISceneActivationStateForegroundActive || state == UISceneActivationStateForegroundInactive) return NO;
        if (state == UISceneActivationStateBackground) hasBackgroundScene = YES;
    }
    if (enteringForeground) return NO;
    if (hasBackgroundScene || enteringBackground || disconnecting) return YES;
    return application.applicationState == UIApplicationStateBackground;
}

#pragma mark - Engine binding

- (void)onAttachedToEngine:(NSObject<FlutterPluginRegistrar> *)binding {
    SJCheckMainThread();
    SJRequireObject(binding, @"binding");
    if ([self isCurrentEngineBinding:binding]) return;
    [self clearEngineBinding];
    if (_engineBindingToken) return;
    NSObject *engineToken = [NSObject new];
    _engineBinding = binding;
    _engineBindingToken = engineToken;
    @try {
        [self addAppLifecycleObserver];
    } @catch (NSException *exception) {
        if (_engineBindingToken == engineToken && [self isCurrentEngineBinding:binding]) {
            SJCleanupAfterFailure(exception, ^{ [self clearEngineBinding]; });
        }
        @throw;
    }
}

- (void)onDetachedFromEngine:(NSObject<FlutterPluginRegistrar> *)binding {
    SJCheckMainThread();
    if ([self isCurrentEngineBinding:binding]) [self clearEngineBinding];
}

- (BOOL)isCurrentEngineBinding:(NSObject<FlutterPluginRegistrar> *)binding {
    SJCheckMainThread();
    return binding != nil && _engineBinding == binding && _engineBindingToken != nil;
}

- (NSObject<FlutterPluginRegistrar> *)engineBinding {
    SJCheckMainThread();
    return _engineBinding;
}

- (BOOL)isEngineAttached {
    SJCheckMainThread();
    return _engineBinding != nil && _engineBindingToken != nil;
}

- (void)clearEngineBinding {
    NSArray *observerTokens = _appObserverTokens;
    // 先使旧绑定失效，再清理快照；不覆盖回调重入建立的新绑定。
    _engineBinding = nil;
    _engineBindingToken = nil;
    _pageViewController = nil;
    _appObserverTokens = nil;
    _appObservationToken = nil;
    _hasNotifiedAppBackgroundState = NO;
    SJRemoveObservers(observerTokens);
}

#pragma mark - ViewController lifecycle

- (void)onAttachedToViewController:(UIViewController *)viewController {
    SJCheckMainThread();
    SJRequireObject(viewController, @"viewController");
    if (![self isEngineAttached] || _pageViewController == viewController) return;
    [self clearViewControllerBinding];
    _pageViewController = viewController;
}

- (void)onDetachedFromViewController:(UIViewController *)viewController {
    SJCheckMainThread();
    if ([self isCurrentViewController:viewController]) [self clearViewControllerBinding];
}

- (BOOL)isCurrentViewController:(UIViewController *)viewController {
    SJCheckMainThread();
    return viewController != nil && [self isEngineAttached] && _pageViewController == viewController;
}

- (UIViewController *)pageViewController {
    SJCheckMainThread();
    return [self isEngineAttached] ? _pageViewController : nil;
}

- (BOOL)isPageAttached {
    SJCheckMainThread();
    return [self isEngineAttached] && _pageViewController != nil;
}

- (void)clearViewControllerBinding {
    _pageViewController = nil;
}

- (void)onPageLifecycleEvent:(SJPageLifecycleEvent)event
          fromViewController:(UIViewController *)viewController {
    SJCheckMainThread();
    if (![self isCurrentViewController:viewController]) return;
    if (event < SJPageLifecycleEventViewDidLoad || event > SJPageLifecycleEventViewDidDisappear) {
        @throw [NSException exceptionWithName:NSInvalidArgumentException
                                       reason:@"Unknown page lifecycle event."
                                     userInfo:nil];
    }
    if (!_pageLifecycleListener) return;
    @try {
        _pageLifecycleListener(event);
    } @catch (NSException *exception) {
        NSLog(@"SJFlutterLifecycle page lifecycle listener failed: %@", exception);
    }
}

@end
