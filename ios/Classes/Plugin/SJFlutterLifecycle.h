#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <Flutter/Flutter.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SJPageLifecycleEvent) {
    SJPageLifecycleEventViewDidLoad,
    SJPageLifecycleEventViewWillAppear,
    SJPageLifecycleEventViewDidAppear,
    SJPageLifecycleEventViewWillDisappear,
    SJPageLifecycleEventViewDidDisappear,
};

/// YES 表示整个 App 进入后台；开始观察时同步一次状态，之后仅在状态改变时通知。
typedef void (^SJAppBackgroundListener)(BOOL appInBackground);

/// 当前页面的 UIKit 生命周期事件；回调中可通过 pageViewController 读取当前宿主。
typedef void (^SJPageLifecycleListener)(SJPageLifecycleEvent event);

/**
 * 每个插件实例持有一份。除初始化外，所有入口、查询和回调均在主线程执行。
 * 使用 FlutterPluginRegistrar 标识引擎绑定；使用方转发绑定、解绑和页面事件。
 * App 前后台独立监听 UIApplication / UIScene 通知，按全部 Scene 聚合。
 * ViewController 事件由宿主的对应 UIKit 方法转发，绑定时不推测页面阶段。
 * 回调被 copy 保存；捕获持有此组件的对象时，应使用 weak 引用。
 */
@interface SJFlutterLifecycle : NSObject

- (instancetype)initWithAppBackgroundListener:(nullable SJAppBackgroundListener)appBackgroundListener
                        pageLifecycleListener:(nullable SJPageLifecycleListener)pageLifecycleListener NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

/// 弱引用当前 registrar，可通过它访问 messenger、textures 等引擎能力。
@property (nonatomic, weak, readonly, nullable) NSObject<FlutterPluginRegistrar> *engineBinding;
@property (nonatomic, weak, readonly, nullable) UIViewController *pageViewController;
@property (nonatomic, readonly, getter=isEngineAttached) BOOL engineAttached;
@property (nonatomic, readonly, getter=isPageAttached) BOOL pageAttached;

/// 引擎绑定时自动开始观察；重复调用不会重复注册。
- (void)addAppLifecycleObserver;
- (void)removeAppLifecycleObserver;

/// Engine
- (void)onAttachedToEngine:(NSObject<FlutterPluginRegistrar> *)binding;
- (void)onDetachedFromEngine:(NSObject<FlutterPluginRegistrar> *)binding;
- (BOOL)isCurrentEngineBinding:(nullable NSObject<FlutterPluginRegistrar> *)binding;

/// ViewController
- (void)onAttachedToViewController:(UIViewController *)viewController;
- (void)onDetachedFromViewController:(UIViewController *)viewController;
- (BOOL)isCurrentViewController:(nullable UIViewController *)viewController;

/// 由当前宿主的 viewDidLoad / viewWillAppear: / viewDidAppear: 等方法转发。
/// 旧宿主的事件会被忽略；viewDidDisappear: 仅通知页面事件，App 状态由系统通知决定。
- (void)onPageLifecycleEvent:(SJPageLifecycleEvent)event fromViewController:(UIViewController *)viewController;

@end

NS_ASSUME_NONNULL_END
