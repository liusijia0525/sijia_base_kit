#import "DeepHost.h"
#import <AppKit/AppKit.h>
#import <sijia_base_kit/SJCrashBridge.h>
#import <sijia_base_kit/SJLogBridge.h>
#import <sijia_base_kit/SJNetworkBridge.h>
#import <sijia_base_kit/SJNetworkUtils.h>
#import <sijia_base_kit/SJNotificationUtils.h>
#import <sijia_base_kit/SJPlatformInfoUtils.h>

void ConfigureMacDeepHost(id<FlutterBinaryMessenger> messenger) {
    NSMutableArray *logs = [NSMutableArray array];
    NSMutableArray *analytics = [NSMutableArray array];
    NSMutableArray *crashes = [NSMutableArray array];
    NSMutableDictionary<NSString *, NSURLSessionDataTask *> *tasks = [NSMutableDictionary dictionary];
    NSMutableArray *requests = [NSMutableArray array];
    NSMutableArray *cancels = [NSMutableArray array];

    SJLogBridge *log = [SJLogBridge shared];
    SJLogBlock originalLog = log.log;
    log.log = ^(SJLogDO *entry) {
        if ([entry.tag isEqualToString:@"MACDeep"]) {
            [logs addObject:@{ @"msg": entry.msg ?: @"", @"level": @(entry.level), @"extra": entry.extra ?: @"" }];
        }
        if (originalLog) originalLog(entry);
    };

    SJUserTrackBlock originalTrack = log.ut;
    log.ut = ^(NSString *event, NSDictionary *extra, NSDictionary *config) {
        if ([event isEqualToString:@"macos-deep-analytics"]) {
            [analytics addObject:@{ @"event": event, @"extra": extra ?: @{}, @"config": config ?: @{} }];
        }
        if (originalTrack) originalTrack(event, extra, config);
    };

    SJCrashBridge *crash = [SJCrashBridge shared];
    SJCrashBlock originalCrash = crash.crash;
    crash.crash = ^(NSString *exception, NSString *stack) {
        if ([exception containsString:@"macos-deep-crash"]) {
            [crashes addObject:@{ @"exception": exception ?: @"", @"stack": stack ?: @"" }];
        }
        if (originalCrash) originalCrash(exception, stack);
    };

    SJNetworkBridge *network = [SJNetworkBridge shared];
    SJNetworkRequestBlock originalRequest = network.request;
    SJNetworkCancelRequestIdBlock originalCancel = network.cancelRequestId;

    FlutterMethodChannel *channel = [FlutterMethodChannel methodChannelWithName:@"sj_macos_deep/host" binaryMessenger:messenger];
    [channel setMethodCallHandler:^(FlutterMethodCall *call, FlutterResult result) {
        if ([call.method isEqualToString:@"snapshot"]) {
            result(@{
                @"logs": logs,
                @"analytics": analytics,
                @"crashes": crashes,
                @"requests": requests,
                @"cancels": cancels,
                @"pending": @(tasks.count),
            });
        } else if ([call.method isEqualToString:@"notice"]) {
            NSDictionary *arguments = [call.arguments isKindOfClass:NSDictionary.class] ? call.arguments : @{};
            NSString *name = [arguments[@"name"] isKindOfClass:NSString.class] ? arguments[@"name"] : @"";
            NSDictionary *info = [arguments[@"info"] isKindOfClass:NSDictionary.class] ? arguments[@"info"] : @{};
            [[SJNotificationUtils shared] sendNotification:name info:info];
            result(@YES);
        } else if ([call.method isEqualToString:@"network.state"]) {
            NSInteger state = [call.arguments integerValue];
            [[SJNetworkUtils shared] onNetworkChanged:state != 0 networkState:state];
            result(@YES);
        } else if ([call.method isEqualToString:@"lifecycle.background"]) {
            [[NSApplication sharedApplication] hide:nil];
            result(@YES);
        } else if ([call.method isEqualToString:@"lifecycle.foreground"]) {
            [[NSApplication sharedApplication] unhideWithoutActivation];
            [[NSApplication sharedApplication] activateIgnoringOtherApps:YES];
            result(@YES);
        } else if ([call.method isEqualToString:@"network.install"]) {
            network.request = ^(SJNetworkRequestDO *request, SJNetworkResponseBlock reply) {
                NSURL *url = [NSURL URLWithString:request.url];
                if (![url.host isEqualToString:@"127.0.0.1"]) {
                    if (originalRequest) originalRequest(request, reply);
                    return;
                }
                NSString *requestId = request.requestId ?: @"";
                [requests addObject:@{ @"id": requestId, @"url": request.url ?: @"", @"config": request.config ?: @{} }];
                NSMutableURLRequest *outgoing = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:8.0];
                outgoing.HTTPMethod = request.method ?: @"GET";
                for (NSString *key in request.headers) {
                    [outgoing setValue:[request.headers[key] description] forHTTPHeaderField:key];
                }
                if (request.body.count > 0) {
                    outgoing.HTTPBody = [NSJSONSerialization dataWithJSONObject:request.body options:0 error:nil];
                    [outgoing setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
                }
                NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:outgoing completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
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
                [cancels addObject:requestId ?: @""];
                NSURLSessionDataTask *task = tasks[requestId];
                if (task) [task cancel];
                else if (originalCancel) originalCancel(requestId);
            };
            result(@YES);
        } else {
            result(FlutterMethodNotImplemented);
        }
    }];
}
