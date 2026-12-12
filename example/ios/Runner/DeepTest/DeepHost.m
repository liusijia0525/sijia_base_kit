#import "DeepHost.h"
#import "GeneratedPluginRegistrant.h"
#import "SJFlutterPluginHelper.h"
#import <sijia_base_kit/UDPBroadcastReceiver.h>

@interface UDPBroadcastReceiver (DeepReceiveSize)
- (void)handleReceivedData:(NSData *)data;
@end
#include <arpa/inet.h>
#include <sys/socket.h>
#include <unistd.h>
#include <errno.h>
#import <sijia_base_kit/SJCrashBridge.h>
#import <sijia_base_kit/SJLogBridge.h>
#import <sijia_base_kit/SJNetworkBridge.h>

static FlutterEngine *DeepSecondaryEngine;
static NSMutableDictionary *DeepSecondaryState;

void ConfigureDeepHost(id<FlutterBinaryMessenger> messenger) {
    NSMutableArray *logs = [NSMutableArray array];
    NSMutableArray *analytics = [NSMutableArray array];
    NSMutableArray *crashes = [NSMutableArray array];
    NSMutableDictionary<NSString *, NSURLSessionDataTask *> *tasks = [NSMutableDictionary dictionary];
    NSMutableArray *requests = [NSMutableArray array];
    NSMutableArray *cancels = [NSMutableArray array];

    SJLogBridge *log = [SJLogBridge shared];
    SJLogBlock originalLog = log.log;
    log.log = ^(SJLogDO *entry) {
        if ([entry.tag isEqualToString:@"IOSDeep"]) {
            [logs addObject:@{@"msg": entry.msg ?: @"", @"level": @(entry.level), @"extra": entry.extra ?: @""}];
        }
        if (originalLog) originalLog(entry);
    };
    SJUserTrackBlock originalTrack = log.ut;
    log.ut = ^(NSString *event, NSDictionary *extra, NSDictionary *config) {
        if ([event isEqualToString:@"ios-deep-analytics"]) {
            [analytics addObject:@{@"event": event, @"extra": extra ?: @{}, @"config": config ?: @{}}];
        }
        if (originalTrack) originalTrack(event, extra, config);
    };
    SJCrashBridge *crash = [SJCrashBridge shared];
    SJCrashBlock originalCrash = crash.crash;
    crash.crash = ^(NSString *exception, NSString *stack) {
        if ([exception containsString:@"ios-deep-crash"]) {
            [crashes addObject:@{@"exception": exception, @"stack": stack ?: @""}];
        }
        if (originalCrash) originalCrash(exception, stack);
    };
    SJNetworkBridge *network = [SJNetworkBridge shared];
    SJNetworkRequestBlock originalRequest = network.request;
    SJNetworkCancelRequestIdBlock originalCancel = network.cancelRequestId;
    FlutterMethodChannel *channel = [FlutterMethodChannel methodChannelWithName:@"sj_ios_deep/host" binaryMessenger:messenger];
    [channel setMethodCallHandler:^(FlutterMethodCall *call, FlutterResult result) {
        if ([call.method isEqualToString:@"snapshot"]) {
            result(@{@"logs": logs, @"analytics": analytics, @"crashes": crashes,
                     @"requests": requests, @"cancels": cancels, @"pending": @(tasks.count)});
        } else if ([call.method isEqualToString:@"notice"]) {
            [SJFlutterPluginHelper sendNotification:call.arguments[@"name"] info:call.arguments[@"info"]];
            result(@YES);
        } else if ([call.method isEqualToString:@"network.state"]) {
            NSInteger state = [call.arguments integerValue];
            [SJFlutterPluginHelper onNetworkChanged:state != 0 networkState:state];
            result(@YES);
        } else if ([call.method isEqualToString:@"network.install"]) {
            network.request = ^(SJNetworkRequestDO *request, SJNetworkResponseBlock reply) {
                NSURL *url = [NSURL URLWithString:request.url];
                if (![@"127.0.0.1" isEqualToString:url.host]) {
                    if (originalRequest) originalRequest(request, reply);
                    return;
                }
                NSString *requestId = request.requestId ?: @"";
                [requests addObject:@{@"id": requestId, @"url": request.url,
                                      @"config": request.config ?: @{}}];
                NSMutableURLRequest *outgoing = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:8.0];
                outgoing.HTTPMethod = request.method;
                for (NSString *key in request.headers) {
                    [outgoing setValue:[request.headers[key] description] forHTTPHeaderField:key];
                }
                if (request.body.count > 0) {
                    outgoing.HTTPBody = [NSJSONSerialization dataWithJSONObject:request.body options:0 error:nil];
                    [outgoing setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
                }
                NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:outgoing
                    completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                        dispatch_async(dispatch_get_main_queue(), ^{
                            [tasks removeObjectForKey:requestId];
                            NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
                            NSDictionary *body = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
                            SJNetworkResponseDO *value = [SJNetworkResponseDO data:[body isKindOfClass:NSDictionary.class] ? body : @{}];
                            value.code = [NSString stringWithFormat:@"%ld", (long)http.statusCode];
                            if (error) value.error = error.code == NSURLErrorCancelled ? @"cancelled" : @"transport";
                            else if (http.statusCode >= 400) value.error = @"http";
                            else if (!body) value.error = @"invalid-json";
                            reply(value);
                        });
                    }];
                tasks[requestId] = task;
                [task resume];
            };
            network.cancelRequestId = ^(NSString *requestId) {
                [cancels addObject:requestId];
                NSURLSessionDataTask *task = tasks[requestId];
                if (task) [task cancel];
                else if (originalCancel) originalCancel(requestId);
            };
            result(@YES);
        } else if ([call.method isEqualToString:@"udp.injectReceivedData"]) {
            NSData *data = [call.arguments dataUsingEncoding:NSUTF8StringEncoding];
            [[UDPBroadcastReceiver shared] handleReceivedData:data];
            result(@(data.length));
        } else if ([call.method isEqualToString:@"udp.open"]) {
            result(@(socket(AF_INET, SOCK_DGRAM, 0)));
        } else if ([call.method isEqualToString:@"udp.close"]) {
            close([call.arguments intValue]);
            result(@YES);
        } else if ([call.method isEqualToString:@"udp.send"]) {
            NSData *bytes = [call.arguments[@"message"] dataUsingEncoding:NSUTF8StringEncoding];
            struct sockaddr_in address = {0};
            address.sin_len = sizeof(address);
            address.sin_family = AF_INET;
            address.sin_port = htons(9696);
            address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
            ssize_t sent = sendto([call.arguments[@"fd"] intValue], bytes.bytes, bytes.length,
                                  0, (struct sockaddr *)&address, sizeof(address));
            result(@{@"sent": @(sent), @"expected": @(bytes.length), @"errno": @(sent < 0 ? errno : 0)});
        } else if ([call.method isEqualToString:@"engine.spawn"]) {
            DeepSecondaryState = [NSMutableDictionary dictionary];
            DeepSecondaryEngine = [[FlutterEngine alloc] initWithName:@"SJDeepSecondary" project:nil allowHeadlessExecution:YES];
            BOOL started = [DeepSecondaryEngine runWithEntrypoint:@"secondary"];
            if (!started) {
                result(@NO);
                return;
            }
            [GeneratedPluginRegistrant registerWithRegistry:DeepSecondaryEngine];
            FlutterMethodChannel *worker = [FlutterMethodChannel methodChannelWithName:@"sj_ios_deep/worker" binaryMessenger:DeepSecondaryEngine.binaryMessenger];
            [worker setMethodCallHandler:^(FlutterMethodCall *message, FlutterResult workerResult) {
                if ([message.method isEqualToString:@"ready"]) {
                    [DeepSecondaryState addEntriesFromDictionary:message.arguments];
                } else if ([message.method isEqualToString:@"received"]) {
                    DeepSecondaryState[@"received"] = message.arguments;
                } else if ([message.method isEqualToString:@"lifecycle"]) {
                    DeepSecondaryState[@"lifecycle"] = message.arguments;
                }
                workerResult(@YES);
            }];
            result(@YES);
        } else if ([call.method isEqualToString:@"engine.state"]) {
            result(DeepSecondaryState ?: @{});
        } else if ([call.method isEqualToString:@"engine.detach"]) {
            [DeepSecondaryEngine destroyContext];
            DeepSecondaryEngine = nil;
            result(@YES);
        } else {
            result(FlutterMethodNotImplemented);
        }
    }];
}
