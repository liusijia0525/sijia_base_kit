#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#import <FlutterMacOS/FlutterMacOS.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SJPageLifecycleEvent) {
    SJPageLifecycleEventViewDidLoad,
    SJPageLifecycleEventViewWillAppear,
    SJPageLifecycleEventViewDidAppear,
    SJPageLifecycleEventViewWillDisappear,
    SJPageLifecycleEventViewDidDisappear,
};

/// YES 表示整个 App 隐藏或全部窗口不可见；失焦但仍可见不算后台。
/// 开始观察时同步一次状态，之后仅在状态改变时通知。
typedef void (^SJAppBackgroundListener)(BOOL appInBackground);

/// 当前页面的 AppKit 生命周期事件；回调中可通过 pageViewController 读取当前宿主。
typedef void (^SJPageLifecycleListener)(SJPageLifecycleEvent event);

/**
 * 每个插件实例持有一份。除初始化外，所有入口、查询和回调均在主线程执行。
 * 使用 FlutterPluginRegistrar 标识引擎绑定；使用方转发绑定、解绑和页面事件。
 * App 前后台独立监听 NSApplication 隐藏/可见性通知，按全部窗口聚合。
 * ViewController 事件由宿主的对应 AppKit 方法转发，绑定时不推测页面阶段。
 * 回调被 copy 保存；捕获持有此组件的对象时，应使用 weak 引用。
 */
@interface SJFlutterLifecycle : NSObject

- (instancetype)initWithAppBackgroundListener:(nullable SJAppBackgroundListener)appBackgroundListener
                        pageLifecycleListener:(nullable SJPageLifecycleListener)pageLifecycleListener NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

/// macOS FlutterPlugin 没有自动 detach 回调。宿主主动关闭引擎前调用此方法，
/// 同步解绑使用该引擎 messenger 的所有组件；引擎/registrar 释放时也会补充解绑。
/// 必须在主线程、引擎 shutDownEngine 之前调用，不会关闭引擎本身。
+ (void)onEngineWillShutDown:(FlutterEngine *)engine;

/// 绑定失效后调用一次，包括显式解绑、切换 registrar、宿主关闭及 registrar 释放。
/// 回调时 isEngineAttached 已为 NO；应捕获 weak 对象并执行可重复的资源清理。
@property (nonatomic, copy, nullable) dispatch_block_t engineDetachedListener;

/// 弱引用当前 registrar，可通过它访问 messenger、textures 等引擎能力。
@property (nonatomic, weak, readonly, nullable) NSObject<FlutterPluginRegistrar> *engineBinding;
@property (nonatomic, weak, readonly, nullable) NSViewController *pageViewController;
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
- (void)onAttachedToViewController:(NSViewController *)viewController;
- (void)onDetachedFromViewController:(NSViewController *)viewController;
- (BOOL)isCurrentViewController:(nullable NSViewController *)viewController;

/// 由当前宿主的 viewDidLoad / viewWillAppear / viewDidAppear 等方法转发。
/// 旧宿主的事件会被忽略；viewDidDisappear 仅通知页面事件，App 状态由系统通知决定。
- (void)onPageLifecycleEvent:(SJPageLifecycleEvent)event fromViewController:(NSViewController *)viewController;

@end

NS_ASSUME_NONNULL_END
