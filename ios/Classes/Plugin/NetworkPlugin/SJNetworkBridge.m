//
//  SJNetworkBridge.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import "SJNetworkBridge.h"

#pragma mark - Bridge

@implementation SJNetworkBridge

+ (instancetype)shared {
    static SJNetworkBridge *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

@end

#pragma mark - RequestDO

@implementation SJNetworkRequestDO

@end

#pragma mark - ResponseDO

@implementation SJNetworkResponseDO

- (id)init {
    self = [super init];
    if (self) {
        _code = nil;
        _error = nil;
        _data = nil;
    }
    return self;
}

+ (SJNetworkResponseDO *)error:(NSString *)error {
    return [SJNetworkResponseDO error:error code:nil];
}

+ (SJNetworkResponseDO *)error:(NSString *)error code:(NSString *)code {
    SJNetworkResponseDO *responseDO = [[SJNetworkResponseDO alloc] init];
    responseDO.code = code;
    responseDO.error = error;
    return responseDO;
}

+ (SJNetworkResponseDO *)data:(NSDictionary *)data {
    SJNetworkResponseDO *responseDO = [[SJNetworkResponseDO alloc] init];
    responseDO.data = data;
    return responseDO;
}

- (NSDictionary *)toDictionary {
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    if (self.code && self.code.length > 0) {
        dict[@"code"] = self.code;
    }
    if (self.error && self.error.length > 0) {
        dict[@"error"] = self.error;
    }
    if (self.data && self.data.count > 0) {
        dict[@"data"] = self.data;
    }
    return dict;
}

@end
