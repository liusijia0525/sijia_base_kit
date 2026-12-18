#import "SJFlutterLifecycle.h"
#import <objc/runtime.h>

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

// registrar 保持 sentinel，sentinel 只弱引用组件；无需改写 Flutter 的方法实现。
@interface SJEngineBindingSentinel : NSObject
@property (nonatomic, copy, nullable) dispatch_block_t onDealloc;
@end

@implementation SJEngineBindingSentinel
- (void)dealloc {
    if (_onDealloc) _onDealloc();
}
@end

static const void *SJEngineBindingSentinelsKey = &SJEngineBindingSentinelsKey;

static NSHashTable<id<FlutterBinaryMessenger>> *SJClosingMessengers(void) {
    static NSHashTable<id<FlutterBinaryMessenger>> *messengers;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        messengers = [NSHashTable hashTableWithOptions:NSPointerFunctionsWeakMemory | NSPointerFunctionsObjectPointerPersonality];
    });
    return messengers;
}

static NSHashTable<SJFlutterLifecycle *> *SJAttachedLifecycles(void) {
    static NSHashTable<SJFlutterLifecycle *> *lifecycles;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ lifecycles = [NSHashTable weakObjectsHashTable]; });
    return lifecycles;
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
    __weak SJEngineBindingSentinel *_engineBindingSentinel;
    dispatch_block_t _engineDetachedListener;
    __weak NSViewController *_pageViewController;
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
    SJEngineBindingSentinel *sentinel = _engineBindingSentinel;
    sentinel.onDealloc = nil;
    __weak NSObject<FlutterPluginRegistrar> *weakBinding = _engineBinding;
    dispatch_block_t removeSentinel = ^{
        NSMutableArray *sentinels = objc_getAssociatedObject(weakBinding, SJEngineBindingSentinelsKey);
        if (sentinel) [sentinels removeObjectIdenticalTo:sentinel];
    };
    if (NSThread.isMainThread) removeSentinel();
    else dispatch_async(dispatch_get_main_queue(), removeSentinel);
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
    // AppKit 的可见性汇总全部窗口；切换应用不会把仍可见的 Flutter 窗口算作后台。
    NSApplication *application = NSApplication.sharedApplication;
    NSArray<NSNotificationName> *names = @[
        NSApplicationDidFinishLaunchingNotification,
        NSApplicationDidHideNotification,
        NSApplicationDidUnhideNotification,
        NSApplicationDidChangeOcclusionStateNotification,
    ];
    @try {
        for (NSNotificationName name in names) {
            id observer = [NSNotificationCenter.defaultCenter addObserverForName:name
                                                                         object:application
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

- (BOOL)appInBackgroundForNotification:(NSNotification *)__unused notification {
    NSApplication *application = NSApplication.sharedApplication;
    // 与 macOS 宿主的 SJPlatformInfoUtils 保持一致：隐藏、全部最小化或完全遮挡才暂停。
    // isActive 只是键盘焦点；窗口可见而失焦时仍然是前台，不能据此停止纹理等任务。
    BOOL visible = (application.occlusionState & NSApplicationOcclusionStateVisible) != 0;
    return application.isHidden || !visible;
}

#pragma mark - Engine binding

+ (void)onEngineWillShutDown:(FlutterEngine *)engine {
    SJCheckMainThread();
    SJRequireObject(engine, @"engine");
    id<FlutterBinaryMessenger> messenger = engine.binaryMessenger;
    if (!messenger || [SJClosingMessengers() containsObject:messenger]) return;
    [SJClosingMessengers() addObject:messenger];
    @try {
        for (SJFlutterLifecycle *lifecycle in SJAttachedLifecycles().allObjects) {
            NSObject<FlutterPluginRegistrar> *binding = lifecycle.engineBinding;
            if (binding && binding.messenger == messenger) [lifecycle clearEngineBinding];
        }
    } @finally {
        [SJClosingMessengers() removeObject:messenger];
    }
}

- (void)setEngineDetachedListener:(dispatch_block_t)listener {
    SJCheckMainThread();
    _engineDetachedListener = [listener copy];
}

- (dispatch_block_t)engineDetachedListener {
    SJCheckMainThread();
    return _engineDetachedListener;
}

- (void)observeRegistrarRelease:(NSObject<FlutterPluginRegistrar> *)binding token:(NSObject *)token {
    NSMutableArray *sentinels = objc_getAssociatedObject(binding, SJEngineBindingSentinelsKey);
    if (!sentinels) {
        sentinels = [NSMutableArray array];
        objc_setAssociatedObject(binding, SJEngineBindingSentinelsKey, sentinels, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    SJEngineBindingSentinel *sentinel = [SJEngineBindingSentinel new];
    __weak SJFlutterLifecycle *weakSelf = self;
    sentinel.onDealloc = ^{
        dispatch_block_t invalidate = ^{
            SJFlutterLifecycle *lifecycle = weakSelf;
            if (lifecycle && lifecycle->_engineBindingToken == token) [lifecycle clearEngineBinding];
        };
        if (NSThread.isMainThread) invalidate();
        else dispatch_async(dispatch_get_main_queue(), invalidate);
    };
    [sentinels addObject:sentinel];
    _engineBindingSentinel = sentinel;
}

- (void)onAttachedToEngine:(NSObject<FlutterPluginRegistrar> *)binding {
    SJCheckMainThread();
    SJRequireObject(binding, @"binding");
    if ([SJClosingMessengers() containsObject:binding.messenger]) return;
    if ([self isCurrentEngineBinding:binding]) return;
    [self clearEngineBinding];
    if (_engineBindingToken) return;
    NSObject *engineToken = [NSObject new];
    _engineBinding = binding;
    _engineBindingToken = engineToken;
    [SJAttachedLifecycles() addObject:self];
    [self observeRegistrarRelease:binding token:engineToken];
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
    NSObject<FlutterPluginRegistrar> *binding = _engineBinding;
    SJEngineBindingSentinel *sentinel = _engineBindingSentinel;
    NSArray *observerTokens = _appObserverTokens;
    BOOL wasAttached = _engineBindingToken != nil;
    // 先使旧绑定失效，再清理快照；不覆盖回调重入建立的新绑定。
    _engineBinding = nil;
    _engineBindingToken = nil;
    _engineBindingSentinel = nil;
    _pageViewController = nil;
    _appObserverTokens = nil;
    _appObservationToken = nil;
    _hasNotifiedAppBackgroundState = NO;
    [SJAttachedLifecycles() removeObject:self];
    sentinel.onDealloc = nil;
    NSMutableArray *sentinels = objc_getAssociatedObject(binding, SJEngineBindingSentinelsKey);
    [sentinels removeObjectIdenticalTo:sentinel];
    @try {
        SJRemoveObservers(observerTokens);
    } @finally {
        if (wasAttached && _engineDetachedListener) {
            @try {
                _engineDetachedListener();
            } @catch (NSException *exception) {
                NSLog(@"SJFlutterLifecycle engine detach listener failed: %@", exception);
            }
        }
    }
}

#pragma mark - ViewController lifecycle

- (void)onAttachedToViewController:(NSViewController *)viewController {
    SJCheckMainThread();
    SJRequireObject(viewController, @"viewController");
    if (![self isEngineAttached] || _pageViewController == viewController) return;
    [self clearViewControllerBinding];
    _pageViewController = viewController;
}

- (void)onDetachedFromViewController:(NSViewController *)viewController {
    SJCheckMainThread();
    if ([self isCurrentViewController:viewController]) [self clearViewControllerBinding];
}

- (BOOL)isCurrentViewController:(NSViewController *)viewController {
    SJCheckMainThread();
    return viewController != nil && [self isEngineAttached] && _pageViewController == viewController;
}

- (NSViewController *)pageViewController {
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
          fromViewController:(NSViewController *)viewController {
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
