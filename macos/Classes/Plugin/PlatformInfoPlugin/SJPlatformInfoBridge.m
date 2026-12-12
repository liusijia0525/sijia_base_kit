//
//  SJPlatformInfoBridge.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import "SJPlatformInfoBridge.h"

@implementation SJPlatformInfoBridge

+ (instancetype)shared {
    static SJPlatformInfoBridge *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

@end
