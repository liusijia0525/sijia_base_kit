//
//  UDPBroadcastReceiver.m
//  sijia_base_kit
//
//  Created by Sijia on 2026/10/14.
//

#import "UDPBroadcastReceiver.h"
#import "SJLogUtils.h"
#import "SJNotificationUtils.h"

#import <Network/Network.h>
#import <arpa/inet.h>
#import <netinet/in.h>

// 与 Android 保持相同的端口和单包长度。
static const uint16_t UDPDefaultPort = 9696;
static const NSUInteger UDPMaxDatagramBytes = 20480;

// 端口通常马上绑上。本地网络权限未决时会停在 waiting，单独放宽等待。
static const NSTimeInterval UDPBindTimeout = 3;
static const NSTimeInterval UDPWaitingTimeout = 30;
static const NSTimeInterval UDPAwaitLimit = 35;

// 同一远端复用连接。源端口不断变化时限制数量，避免集合一直增长。
static const NSUInteger UDPMaxConnections = 32;

// 监听就绪后又失效时继续重绑。间隔逐步拉长，避免端口刚释放时立刻失败。
static const NSTimeInterval UDPRestartDelay = 0.5;
static const NSTimeInterval UDPRestartMaxDelay = 2;
static const NSUInteger UDPMaxJSONDepth = 32;
static NSString * const UDPServerName = @"AirTransferServer";

static NSString * const UDPLogTag = @"UDPBroadcastReceiver";
static void *UDPBroadcastQueueKey = &UDPBroadcastQueueKey;

/** 把 Network 错误转成日志文本，避免把 nw_error_t 当成 NSError。 */
static NSString *UDPErrorDescription(nw_error_t error) {
    if (error == nil) {
        return @"未知网络错误";
    }
    return [NSString stringWithFormat:@"domain=%d, code=%d",
            (int)nw_error_get_error_domain(error), nw_error_get_error_code(error)];
}

/** 一轮监听的私有绑定结果，多个订阅可以等待同一轮。 */
@interface UDPBroadcastStartRequest : NSObject

@property (nonatomic, strong) NSCondition *condition;
@property (nonatomic, assign) BOOL completed;
@property (nonatomic, assign) BOOL success;

@end

@implementation UDPBroadcastStartRequest

/** 建立本轮绑定的条件等待对象。 */
- (instancetype)initPrivate {
    self = [super init];
    if (self) {
        _condition = [[NSCondition alloc] init];
    }
    return self;
}

@end

@interface UDPBroadcastSubscription ()

// 这些状态统一由接收器的订阅锁保护，不直接暴露给调用方。
@property (nonatomic, strong) UDPBroadcastReceiver *receiver;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *tickets;
@property (nonatomic, assign) BOOL closed;

/** 仅由接收器建立订阅入口。 */
- (instancetype)initWithReceiver:(UDPBroadcastReceiver *)receiver;

@end

@interface UDPBroadcastReceiver ()

// 订阅锁只负责票据和计数；接收队列永不反向获取它，绑定等待必须在锁外执行。
@property (nonatomic, strong) NSLock *subscriptionLock;
@property (nonatomic, strong) dispatch_queue_t startQueue;
@property (nonatomic, assign) NSUInteger activeSubscriptionCount;
@property (nonatomic, assign) NSInteger nextTicket;

/** 登记订阅，并在专用队列等待端口绑定。 */
- (void)startSubscription:(UDPBroadcastSubscription *)subscription completion:(UDPBroadcastStartCompletion)completion;
/** 释放当前订阅入口拥有的指定票据。 */
- (BOOL)stopSubscription:(UDPBroadcastSubscription *)subscription ticket:(NSInteger)ticket;
/** 关闭入口，取消全部剩余票据。 */
- (void)closeSubscription:(UDPBroadcastSubscription *)subscription;

// 下面这些状态只在接收队列上访问。
@property (nonatomic, strong) dispatch_queue_t queue;
@property (nonatomic, strong, nullable) nw_listener_t listener;
@property (nonatomic, strong) NSMutableArray<nw_connection_t> *connections;
@property (nonatomic, strong, nullable) UDPBroadcastStartRequest *currentRequest;
// 监听结束或开始新轮次时更新，其他队列据此丢掉上一轮排队的广播。
@property (atomic, assign) NSUInteger deliveryGeneration;
@property (nonatomic, assign) BOOL accepting;
@property (nonatomic, assign) BOOL ready;
@property (nonatomic, assign) nw_listener_state_t lastState;
@property (nonatomic, assign) NSUInteger attempt;
@property (nonatomic, assign) NSUInteger restartGeneration;
@property (nonatomic, assign) NSUInteger restartCount;
// 恢复状态跨多次重绑保留，不能使用单个监听器的 ready 判断是否继续重试。
@property (nonatomic, assign) BOOL recovering;
// 延迟期间也有独立的绑定请求，新订阅只加入等待，不提前启动或重置重试预算。
@property (nonatomic, assign) BOOL restartScheduled;

@end

@implementation UDPBroadcastSubscription

/** 保存所属接收器，票据只允许由该接收器登记和清理。 */
- (instancetype)initWithReceiver:(UDPBroadcastReceiver *)receiver {
    self = [super init];
    if (self) {
        _receiver = receiver;
        _tickets = [NSMutableArray array];
    }
    return self;
}

/** 调用方未显式关闭时补充清理，不能遗留共享监听计数。 */
- (void)dealloc {
    [_receiver closeSubscription:self];
}

/** 将异步启动完整交给所属接收器。 */
- (void)startWithCompletion:(UDPBroadcastStartCompletion)completion {
    [self.receiver startSubscription:self completion:completion];
}

/** 按票据释放一次订阅。 */
- (BOOL)stopWithTicket:(NSInteger)ticket {
    return [self.receiver stopSubscription:self ticket:ticket];
}

/** 永久关闭当前入口，重复关闭不会重复扣减计数。 */
- (void)close {
    [self.receiver closeSubscription:self];
}

@end

@implementation UDPBroadcastReceiver

#pragma mark - 单例

+ (instancetype)shared {
    static UDPBroadcastReceiver *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[UDPBroadcastReceiver alloc] initPrivate];
    });
    return instance;
}

- (instancetype)initPrivate {
    self = [super init];
    if (self) {
        _subscriptionLock = [[NSLock alloc] init];
        _startQueue = dispatch_queue_create("udp.receiver.start", DISPATCH_QUEUE_SERIAL);
        _queue = dispatch_queue_create("udp.receiver.queue", DISPATCH_QUEUE_SERIAL);
        dispatch_queue_set_specific(_queue, UDPBroadcastQueueKey, UDPBroadcastQueueKey, NULL);
        _connections = [NSMutableArray array];
    }
    return self;
}

/** 已在接收队列上时直接执行，避免同步派发到自己造成死锁。 */
- (void)performOnQueue:(dispatch_block_t)block {
    if (dispatch_get_specific(UDPBroadcastQueueKey) == UDPBroadcastQueueKey) {
        block();
    } else {
        dispatch_sync(self.queue, block);
    }
}

#pragma mark - 订阅管理

/** 创建独立入口，共享接收器不强持有入口，避免阻止调用方自动清理。 */
- (UDPBroadcastSubscription *)createSubscription {
    return [[UDPBroadcastSubscription alloc] initWithReceiver:self];
}

/** 先同步登记票据，再异步启动；排队期间关闭入口也能撤销尚未开始的监听。 */
- (void)startSubscription:(UDPBroadcastSubscription *)subscription completion:(UDPBroadcastStartCompletion)completion {
    [self.subscriptionLock lock];
    if (subscription.closed) {
        [self.subscriptionLock unlock];
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(0, NO);
        });
        return;
    }
    NSInteger ticket = ++self.nextTicket;
    [subscription.tickets addObject:@(ticket)];
    self.activeSubscriptionCount++;
    [self.subscriptionLock unlock];
    dispatch_async(self.startQueue, ^{
        [self finishStartForSubscription:subscription ticket:ticket completion:completion];
    });
}

/**
 * 活票据才允许登记监听，检查和登记使用同一把锁，避免先停止后被排队启动复活。
 * 接收队列不获取订阅锁，因此锁内提交同步启停安全；真正的绑定等待放在锁外。
 */
- (void)finishStartForSubscription:(UDPBroadcastSubscription *)subscription
                          ticket:(NSInteger)ticket
                      completion:(UDPBroadcastStartCompletion)completion {
    [self.subscriptionLock lock];
    UDPBroadcastStartRequest *request = nil;
    if ([subscription.tickets containsObject:@(ticket)]) {
        request = [self beginStart];
    }
    [self.subscriptionLock unlock];
    BOOL started = request != nil && [self awaitStart:request];
    [self.subscriptionLock lock];
    BOOL alive = [subscription.tickets containsObject:@(ticket)];
    BOOL accepted = alive && started;
    if (alive && !started) {
        // 失败只撤销本次票据；已被停止的票据不能再次扣减。
        [subscription.tickets removeObject:@(ticket)];
        [self removeSubscriptionCount:1];
    }
    [self.subscriptionLock unlock];
    dispatch_async(dispatch_get_main_queue(), ^{
        // 等待主线程期间可能已停止或关闭，交付前再次确认票据仍有效。
        [self.subscriptionLock lock];
        BOOL aliveAtDelivery = !subscription.closed && [subscription.tickets containsObject:@(ticket)];
        [self.subscriptionLock unlock];
        completion(ticket, accepted && aliveAtDelivery);
    });
}

/** 指定票据只在所属入口有效，重复停止不能影响其他入口或其他票据。 */
- (BOOL)stopSubscription:(UDPBroadcastSubscription *)subscription ticket:(NSInteger)ticket {
    [self.subscriptionLock lock];
    if (![subscription.tickets containsObject:@(ticket)]) {
        [self.subscriptionLock unlock];
        return NO;
    }
    [subscription.tickets removeObject:@(ticket)];
    [self removeSubscriptionCount:1];
    [self.subscriptionLock unlock];
    return YES;
}

/** 标记入口永久关闭，并一次释放本入口全部剩余票据。 */
- (void)closeSubscription:(UDPBroadcastSubscription *)subscription {
    [self.subscriptionLock lock];
    subscription.closed = YES;
    NSUInteger removed = subscription.tickets.count;
    [subscription.tickets removeAllObjects];
    [self removeSubscriptionCount:removed];
    [self.subscriptionLock unlock];
}

/** 只有全局最后一张票据被释放才停止共享监听，调用方必须持有订阅锁。 */
- (void)removeSubscriptionCount:(NSUInteger)removed {
    if (removed == 0) {
        return;
    }
    self.activeSubscriptionCount -= removed;
    if (self.activeSubscriptionCount == 0) {
        [self stop];
    }
}

#pragma mark - 私有监听启停

/** 登记当前监听轮次，恢复期间加入待绑定请求，就绪监听才可复用成功结果。 */
- (UDPBroadcastStartRequest *)beginStart {
    __block UDPBroadcastStartRequest *request = nil;
    [self performOnQueue:^{
        self.accepting = YES;
        if (self.listener == nil) {
            // 自动恢复中的新订阅沿用当前重试间隔；用户重新启动时从头计算间隔。
            if (!self.recovering) {
                self.restartCount = 0;
            }
            [self prepareStartRequestOnQueue];
        }
        request = self.currentRequest;
        if (self.listener == nil && !self.restartScheduled) {
            [self startListenerOnQueue];
        }
    }];
    return request;
}

/** 为下一次绑定准备独立结果，绝不把上一监听器的成功结果交给重绑调用方。 */
- (void)prepareStartRequestOnQueue {
    if (self.currentRequest == nil || self.currentRequest.completed) {
        self.deliveryGeneration++;
        self.currentRequest = [[UDPBroadcastStartRequest alloc] initPrivate];
    }
}

/** 等待指定轮次绑定。某一次等待超时只放弃自己的票据，不拆掉其他订阅还在用的监听。 */
- (BOOL)awaitStart:(UDPBroadcastStartRequest *)request {
    if (request == nil) {
        return NO;
    }
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:UDPAwaitLimit];
    [request.condition lock];
    while (!request.completed) {
        if (![request.condition waitUntilDate:deadline]) {
            break;
        }
    }
    BOOL completed = request.completed;
    BOOL success = request.success;
    [request.condition unlock];
    if (!completed) {
        [SJLogUtils logE:@"UDP 绑定超时" extra:nil tag:UDPLogTag];
        return NO;
    }
    return success;
}

/** 同步提交底层停止，让后续新票据可以开始独立的一轮监听。 */
- (void)stop {
    [self performOnQueue:^{
        [self stopOnQueue];
    }];
}

#pragma mark - 监听器

/** 创建绑定到 IPv4 通配地址的监听器，并开始等待就绪。 */
- (void)startListenerOnQueue {
    if (!self.accepting || self.listener != nil) {
        return;
    }
    [self prepareStartRequestOnQueue];
    nw_listener_t listener = [self listenerForPort:UDPDefaultPort];
    if (listener == nil) {
        [SJLogUtils logE:@"创建 UDP Listener 失败" extra:nil tag:UDPLogTag];
        [self failCurrentRequestOnQueue];
        return;
    }
    [self installListener:listener];
}

/**
 * 服务发现广播发往 IPv4。监听 0.0.0.0，与 Android 的通配绑定一致。
 * 创建失败时返回 nil。
 */
- (nullable nw_listener_t)listenerForPort:(uint16_t)port {
    nw_parameters_t parameters = nw_parameters_create_secure_udp(
            NW_PARAMETERS_DISABLE_PROTOCOL, NW_PARAMETERS_DEFAULT_CONFIGURATION);
    nw_parameters_set_reuse_local_address(parameters, true);
    struct sockaddr_in address;
    memset(&address, 0, sizeof(address));
    address.sin_len = sizeof(address);
    address.sin_family = AF_INET;
    address.sin_port = htons(port);
    address.sin_addr.s_addr = htonl(INADDR_ANY);
    nw_endpoint_t endpoint = nw_endpoint_create_address((const struct sockaddr *)&address);
    nw_parameters_set_local_endpoint(parameters, endpoint);
    return nw_listener_create(parameters);
}

/** 挂上状态和连接回调。调用者必须位于接收队列。 */
- (void)installListener:(nw_listener_t)listener {
    self.attempt++;
    NSUInteger attempt = self.attempt;
    self.ready = NO;
    self.lastState = nw_listener_state_invalid;
    self.listener = listener;
    nw_listener_set_queue(listener, self.queue);
    __weak typeof(self) weakSelf = self;
    nw_listener_set_state_changed_handler(listener, ^(nw_listener_state_t state, nw_error_t error) {
        [weakSelf handleListenerState:state error:error attempt:attempt];
    });
    nw_listener_set_new_connection_handler(listener, ^(nw_connection_t connection) {
        [weakSelf acceptConnection:connection attempt:attempt];
    });
    nw_listener_start(listener);
    if (self.currentRequest != nil && !self.currentRequest.completed) {
        [self scheduleBindTimeoutForAttempt:attempt request:self.currentRequest after:UDPBindTimeout extendWhileWaiting:YES];
    }
    [SJLogUtils logD:[NSString stringWithFormat:@"开始监听 UDP 广播 port=%u", UDPDefaultPort]
               extra:nil tag:UDPLogTag];
}

/** 忽略过期状态；就绪时结束恢复，失败时统一结束本次绑定并决定是否继续恢复。 */
- (void)handleListenerState:(nw_listener_state_t)state error:(nw_error_t)error attempt:(NSUInteger)attempt {
    if (self.attempt != attempt || self.listener == nil) {
        return;
    }
    self.lastState = state;
    [SJLogUtils logD:[NSString stringWithFormat:@"UDP Listener state: %@", @(state)]
               extra:error != nil ? UDPErrorDescription(error) : nil tag:UDPLogTag];
    if (state == nw_listener_state_ready) {
        self.ready = YES;
        self.recovering = NO;
        self.restartCount = 0;
        [self finishRequest:self.currentRequest success:YES];
        return;
    }
    if (state != nw_listener_state_failed && state != nw_listener_state_cancelled) {
        return;
    }
    // 初次绑定失败直接返回失败；运行后失效则一直重绑，直到再次就绪或订阅全部停止。
    self.recovering = self.recovering || (self.ready && self.accepting);
    [self failCurrentRequestOnQueue];
}

/**
 * 普通绑定使用短超时。状态仍是 waiting 时再等到本地网络权限有结果。
 * extendWhileWaiting 只在第一次生效，避免权限一直未决时无限推迟。
 */
- (void)scheduleBindTimeoutForAttempt:(NSUInteger)attempt
                              request:(UDPBroadcastStartRequest *)request
                                after:(NSTimeInterval)delay
                   extendWhileWaiting:(BOOL)extendWhileWaiting {
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), self.queue, ^{
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (strongSelf == nil || strongSelf.attempt != attempt ||
                strongSelf.currentRequest != request || request.completed) {
            return;
        }
        if (extendWhileWaiting && strongSelf.lastState == nw_listener_state_waiting) {
            [SJLogUtils logD:@"UDP 正在等待本地网络" extra:nil tag:UDPLogTag];
            [strongSelf scheduleBindTimeoutForAttempt:attempt
                                              request:request
                                                after:(UDPWaitingTimeout - UDPBindTimeout)
                                   extendWhileWaiting:NO];
            return;
        }
        [SJLogUtils logE:@"UDP 绑定超时" extra:nil tag:UDPLogTag];
        [strongSelf failCurrentRequestOnQueue];
    });
}

/** 订阅还在时继续重绑。延迟期间先建立本次请求，新订阅只加入等待。 */
- (void)scheduleRestartOnQueue {
    if (!self.accepting) {
        self.recovering = NO;
        return;
    }
    self.restartCount++;
    NSTimeInterval delay = MIN(UDPRestartDelay * self.restartCount, UDPRestartMaxDelay);
    self.restartGeneration++;
    NSUInteger generation = self.restartGeneration;
    self.restartScheduled = YES;
    [self prepareStartRequestOnQueue];
    [SJLogUtils logD:@"UDP 监听中断，准备重新绑定" extra:nil tag:UDPLogTag];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), self.queue, ^{
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (strongSelf == nil || generation != strongSelf.restartGeneration ||
                !strongSelf.restartScheduled || !strongSelf.accepting || strongSelf.listener != nil) {
            return;
        }
        strongSelf.restartScheduled = NO;
        [strongSelf startListenerOnQueue];
    });
}

/** 创建失败、异步失败和超时统一收口；本次等待返回失败，有效的旧订阅继续恢复。 */
- (void)failCurrentRequestOnQueue {
    UDPBroadcastStartRequest *request = self.currentRequest;
    [self teardownOnQueue];
    if (request != nil && !request.completed) {
        [self finishRequest:request success:NO];
    }
    if (self.currentRequest == request) {
        self.currentRequest = nil;
    }
    self.restartScheduled = NO;
    if (self.recovering && self.accepting) {
        [self scheduleRestartOnQueue];
    }
}

/** 停止接收。正在等待绑定的调用方会收到失败。 */
- (void)stopOnQueue {
    if (!self.accepting && self.listener == nil && self.connections.count == 0 &&
            self.currentRequest == nil && !self.restartScheduled) {
        return;
    }
    self.accepting = NO;
    self.recovering = NO;
    self.restartScheduled = NO;
    self.restartCount = 0;
    self.restartGeneration++;
    BOOL hadListener = self.listener != nil || self.connections.count > 0;
    [self teardownOnQueue];
    if (self.currentRequest != nil && !self.currentRequest.completed) {
        [self finishRequest:self.currentRequest success:NO];
    }
    self.currentRequest = nil;
    if (hadListener) {
        [SJLogUtils logD:@"UDP Listener 已停止" extra:nil tag:UDPLogTag];
    }
}

/** 释放监听和连接。不改变 accepting，调用者必须位于接收队列。 */
- (void)teardownOnQueue {
    self.attempt++;
    self.deliveryGeneration++;
    self.ready = NO;
    if (self.listener != nil) {
        nw_listener_set_state_changed_handler(self.listener, nil);
        nw_listener_set_new_connection_handler(self.listener, nil);
        nw_listener_cancel(self.listener);
        self.listener = nil;
    }
    for (nw_connection_t connection in self.connections) {
        nw_connection_set_state_changed_handler(connection, nil);
        nw_connection_cancel(connection);
    }
    [self.connections removeAllObjects];
}

/** 只完成一次绑定等待，保留最先出现的成功或失败。 */
- (void)finishRequest:(UDPBroadcastStartRequest *)request success:(BOOL)success {
    if (request == nil) {
        return;
    }
    [request.condition lock];
    if (!request.completed) {
        request.completed = YES;
        request.success = success;
        [request.condition broadcast];
    }
    [request.condition unlock];
}

#pragma mark - 收包

/** 收下一条新连接。过期监听或连接过多时直接取消。 */
- (void)acceptConnection:(nw_connection_t)connection attempt:(NSUInteger)attempt {
    if (connection == nil || self.attempt != attempt || self.listener == nil) {
        if (connection != nil) {
            nw_connection_cancel(connection);
        }
        return;
    }
    while (self.connections.count >= UDPMaxConnections) {
        [self removeConnection:self.connections.firstObject];
    }
    [self.connections addObject:connection];
    nw_connection_set_queue(connection, self.queue);
    // 状态回调不能强持有自己的连接，集合负责让它保持存活。
    __weak typeof(self) weakSelf = self;
    __weak nw_connection_t weakConnection = connection;
    __block BOOL receiving = NO;
    nw_connection_set_state_changed_handler(connection, ^(nw_connection_state_t state, nw_error_t error) {
        __strong typeof(weakSelf) receiver = weakSelf;
        nw_connection_t activeConnection = weakConnection;
        if (receiver == nil || activeConnection == nil || receiver.attempt != attempt ||
                ![receiver.connections containsObject:activeConnection]) {
            return;
        }
        if (state == nw_connection_state_ready && !receiving) {
            // 只在第一次就绪时开始读，后面的包由完成回调继续读。
            receiving = YES;
            [receiver receiveOnConnection:activeConnection attempt:attempt];
            return;
        }
        if (state == nw_connection_state_failed || state == nw_connection_state_cancelled) {
            if (error != nil) {
                [SJLogUtils logE:@"UDP 连接失败" extra:UDPErrorDescription(error) tag:UDPLogTag];
            }
            [receiver removeConnection:activeConnection];
        }
    });
    nw_connection_start(connection);
}

/** 读取一个 UDP 数据报，成功后继续读同一连接的下一条。 */
- (void)receiveOnConnection:(nw_connection_t)connection attempt:(NSUInteger)attempt {
    __weak typeof(self) weakSelf = self;
    __weak nw_connection_t weakConnection = connection;
    nw_connection_receive_message(connection,
            ^(dispatch_data_t content, nw_content_context_t __unused context, bool __unused isComplete, nw_error_t error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        nw_connection_t activeConnection = weakConnection;
        if (strongSelf == nil || activeConnection == nil || strongSelf.attempt != attempt ||
                strongSelf.listener == nil || ![strongSelf.connections containsObject:activeConnection]) {
            return;
        }
        if (content != nil) {
            [strongSelf handleReceivedData:[strongSelf dataFromDispatchData:content]];
        }
        if (error != nil) {
            [SJLogUtils logE:@"UDP 接收错误" extra:UDPErrorDescription(error) tag:UDPLogTag];
            [strongSelf removeConnection:activeConnection];
            return;
        }
        [strongSelf receiveOnConnection:activeConnection attempt:attempt];
    });
}

/** 立刻复制 dispatch_data 的各段，避免回调返回后裸指针失效。 */
- (NSData *)dataFromDispatchData:(dispatch_data_t)content {
    NSMutableData *data = [NSMutableData dataWithCapacity:dispatch_data_get_size(content)];
    dispatch_data_apply(content, ^bool(dispatch_data_t __unused region, size_t __unused offset, const void *buffer, size_t size) {
        if (buffer != NULL && size > 0) {
            [data appendBytes:buffer length:size];
        }
        return true;
    });
    return data;
}

/** 移除已经失败或结束的连接。 */
- (void)removeConnection:(nw_connection_t)connection {
    if (connection == nil) {
        return;
    }
    nw_connection_set_state_changed_handler(connection, nil);
    nw_connection_cancel(connection);
    [self.connections removeObjectIdenticalTo:connection];
}

/** 解析 UTF-8 广播。超长包丢弃，与 Android 的接收缓冲区一致。 */
- (void)handleReceivedData:(NSData *)data {
    if (data.length == 0 || data.length > UDPMaxDatagramBytes) {
        if (data.length > UDPMaxDatagramBytes) {
            [SJLogUtils logE:@"UDP 广播超过长度限制" extra:@(data.length).stringValue tag:UDPLogTag];
        }
        return;
    }
    NSString *message = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (message == nil) {
        return;
    }
    // 解析不占用接收队列，避免和同步启停互相等待。
    NSUInteger generation = self.deliveryGeneration;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        [self deliverMessage:message generation:generation];
    });
}

/** 只把仍属于这一轮的 AirTransferServer 广播通知给 Flutter。 */
- (void)deliverMessage:(NSString *)message generation:(NSUInteger)generation {
    if (self.deliveryGeneration != generation) {
        return;
    }
    NSDictionary *server = [self parseServer:message];
    if (server == nil) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.deliveryGeneration != generation) {
            return;
        }
        [[SJNotificationUtils shared] sendNotification:UDPServerName info:server];
    });
}

/** 过滤空白、非对象和超深 JSON。解析失败时返回 nil，不中断后续收包。 */
- (NSDictionary *)parseServer:(NSString *)message {
    NSString *text = [message stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (![text hasPrefix:@"{"] || ![text hasSuffix:@"}"] || ![self jsonDepthSafe:text]) {
        return nil;
    }
    NSError *error = nil;
    id object = [NSJSONSerialization JSONObjectWithData:[text dataUsingEncoding:NSUTF8StringEncoding]
                                              options:0 error:&error];
    if (error != nil || ![object isKindOfClass:NSDictionary.class]) {
        if (error != nil) {
            [SJLogUtils logE:@"UDP JSON 解析失败" extra:error.localizedDescription tag:UDPLogTag];
        }
        return nil;
    }
    id name = ((NSDictionary *)object)[@"name"];
    if (![name isKindOfClass:NSString.class] || ![name isEqualToString:UDPServerName]) {
        return nil;
    }
    return object;
}

/** 忽略字符串中的括号。根对象计为第一层，超深或括号未闭合时返回 NO。 */
- (BOOL)jsonDepthSafe:(NSString *)text {
    NSUInteger depth = 0;
    BOOL inString = NO;
    BOOL escape = NO;
    for (NSUInteger index = 0; index < text.length; index++) {
        unichar character = [text characterAtIndex:index];
        if (inString) {
            if (escape) {
                escape = NO;
            } else if (character == '\\') {
                escape = YES;
            } else if (character == '"') {
                inString = NO;
            }
            continue;
        }
        if (character == '"') {
            inString = YES;
        } else if (character == '{' || character == '[') {
            depth++;
            if (depth > UDPMaxJSONDepth) {
                return NO;
            }
        } else if (character == '}' || character == ']') {
            if (depth == 0) {
                return NO;
            }
            depth--;
        }
    }
    return depth == 0;
}

@end
