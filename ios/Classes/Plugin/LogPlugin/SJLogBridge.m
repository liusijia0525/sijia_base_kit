//
//  SJLogBridge.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import "SJLogBridge.h"

#pragma mark - Bridge

@implementation SJLogBridge

+ (instancetype)shared {
    static SJLogBridge *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

@end

#pragma mark - DO

@implementation SJLogDO

- (NSString *)description {
    NSMutableString *str = [[NSMutableString alloc] init];
    
    // level
    switch (self.level) {
        case SJLogDebug:
            [str appendString:@"[Debug]"];
            break;
        case SJLogInfo:
            [str appendString:@"[Info]"];
            break;
        case SJLogError:
            [str appendString:@"[Error]"];
            break;
        default:
            break;
    }
    
    // tag & tag1 & tag2 & tag3
    [str appendFormat:@"[%@]", self.tag];
    if (self.tag1 && self.tag1.length > 0) {
        [str appendFormat:@"[%@]", self.tag1];
        if (self.tag2 && self.tag2.length > 0) {
            [str appendFormat:@"[%@]", self.tag2];
            if (self.tag3 && self.tag3.length > 0) {
                [str appendFormat:@"[%@]", self.tag3];
            }
        }
    }
    
    // msg
    [str appendFormat:@" %@", self.msg];
    
    // extra
    if (self.extra) {
        [str appendFormat:@" extra=%@", self.extra];
    }

    return str;
}

@end
