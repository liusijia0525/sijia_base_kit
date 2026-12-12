//
//  SJFlutterPlugin.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/22.
//

#import <Foundation/Foundation.h>
#import "SJArgumentParser.h"
#import "SJMainThread.h"

#if TARGET_OS_IPHONE
#import <Flutter/Flutter.h>
#else
#import <FlutterMacOS/FlutterMacOS.h>
#endif

NS_ASSUME_NONNULL_BEGIN

@interface SJFlutterPlugin : NSObject <FlutterPlugin, FlutterStreamHandler>

// Channel
@property (nonatomic, strong, readonly) FlutterMethodChannel *methodChannel;
@property (nonatomic, strong, readonly) FlutterEventChannel *eventChannel;

// Instance
- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> * _Nonnull)registrar
             methodName:(NSString * _Nullable)methodName;

- (id)initWithRegistrar:(NSObject<FlutterPluginRegistrar> * _Nonnull)registrar
             methodName:(NSString * _Nullable)methodName
              eventName:(NSString * _Nullable)eventName;

// Invoke method Of Flutter
- (void)invokeMethod:(NSString * _Nonnull)method arguments:(id _Nonnull)arguments;
- (void)invokeMethod:(NSString * _Nonnull)method arguments:(id _Nonnull)arguments result:(FlutterResult)callback;

// Send event To Flutter
- (void)sendEventToFlutter:(NSString * _Nonnull)name info:(NSDictionary * _Nullable)info;

@end

NS_ASSUME_NONNULL_END
