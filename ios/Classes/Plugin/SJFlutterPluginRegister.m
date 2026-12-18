//
//  SJFlutterPluginRegister.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/22.
//

#import "SJFlutterPluginRegister.h"
#import "SJLogPlugin.h"
#import "SJCachePlugin.h"
#import "SJCrashPlugin.h"
#import "SJNetworkPlugin.h"
#import "SJNotificationPlugin.h"
#import "SJFilePathPlugin.h"
#import "SJFileStoragePlugin.h"
#import "SJPlatformInfoPlugin.h"
#import "AirTransferPlugin.h"

@implementation SJFlutterPluginRegister

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
    [SJLogPlugin registerWithRegistrar:registrar];
    [SJCachePlugin registerWithRegistrar:registrar];
    [SJCrashPlugin registerWithRegistrar:registrar];
    [SJNetworkPlugin registerWithRegistrar:registrar];
    [SJNotificationPlugin registerWithRegistrar:registrar];
    [SJFilePathPlugin registerWithRegistrar:registrar];
    [SJFileStoragePlugin registerWithRegistrar:registrar];
    [SJPlatformInfoPlugin registerWithRegistrar:registrar];
    [AirTransferPlugin registerWithRegistrar:registrar];
}

@end
