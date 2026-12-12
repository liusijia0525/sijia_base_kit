//
//  SJCrashBridge.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/11/30.
//

#import "SJCrashBridge.h"

@implementation SJCrashBridge

+ (instancetype)shared {
    static SJCrashBridge *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

@end
