//
//  SJCacheManager.m
//  sijia_base_kit
//
//  Created by Sijia on 2023/3/29.
//

#import "SJCacheManager.h"

@interface SJCacheManager()

@property (nonatomic, strong, readwrite) NSMutableDictionary *caches;

@end

@implementation SJCacheManager

+ (instancetype)shared {
    static SJCacheManager *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
        instance.caches = [NSMutableDictionary dictionary];
    });
    return instance;
}

@end
