//
//  SJFlutterPlugin.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/22.
//

#import "SJFlutterPlugin.h"

@interface SJFlutterPlugin()

@property (nonatomic, strong) FlutterEventSink eventSink;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *eventList;

@end

@implementation SJFlutterPlugin

#pragma mark - <FlutterPlugin>

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    NSLog(@"SJFlutterPlugin:: 子类需要重写该方法!!!");
}

#pragma mark - 实例

- (void)dealloc {
    NSLog(@"dealloc:: %@", NSStringFromClass([self class]));
}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar
             methodName:(NSString *)methodName {
    return [self initWithRegistrar:registrar methodName:methodName eventName:nil];
}

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar
             methodName:(NSString *)methodName
              eventName:(NSString *)eventName {
    self = [super init];
    if (self) {
        // Method
        if (methodName && methodName.length > 0) {
            _methodChannel = [FlutterMethodChannel methodChannelWithName:methodName binaryMessenger:[registrar messenger]];
        }
        // Event
        if (eventName && eventName.length > 0) {
            _eventChannel = [FlutterEventChannel eventChannelWithName:eventName binaryMessenger:[registrar messenger]];
            [_eventChannel setStreamHandler:self];
            _eventList = [NSMutableArray new];
        }
        
    }
    return self;
}

#pragma mark - <FlutterStreamHandler>

- (FlutterError *)onListenWithArguments:(id)arguments eventSink:(FlutterEventSink)eventSink {
    [SJMainThread sync:^{
        self.eventSink = eventSink;
        if (self.eventList && self.eventList.count > 0) {
            for (NSDictionary *event in self.eventList) {
                self.eventSink(event);
            }
            [self.eventList removeAllObjects];
        }
    }];
    return nil;
}

- (FlutterError *)onCancelWithArguments:(id)arguments {
    [SJMainThread sync:^{
        self.eventSink = nil;
    }];
    return nil;
}

#pragma mark - Invoke method Of Flutter

- (void)invokeMethod:(NSString*)method arguments:(id)arguments {
    if (self.methodChannel) {
        [self.methodChannel invokeMethod:method arguments:arguments];
    }
}

- (void)invokeMethod:(NSString*)method arguments:(id)arguments result:(FlutterResult)callback {
    if (self.methodChannel) {
        [self.methodChannel invokeMethod:method arguments:arguments result:callback];
    }
}

#pragma mark - Send Event to Flutter

- (void)sendEventToFlutter:(NSString *)name info:(NSDictionary *)info {
    if (name && name.length > 0) {
        NSDictionary *event = @{@"name": name, @"info": info ?: @{}};
        [self _sendEventToFlutter:event];
    }
}

- (void)_sendEventToFlutter:(NSDictionary *)event {
    [SJMainThread sync:^{
        //
        if (self.eventSink == nil) {
            if (self.eventList) {
                [self.eventList addObject:event];
            }
            return;
        }
        
        // send
        if (self.eventSink && event) {
            self.eventSink(event);
        }
    }];
}

@end
