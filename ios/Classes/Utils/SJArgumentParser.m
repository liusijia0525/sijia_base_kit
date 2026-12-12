//
//  SJArgumentParser.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import "SJArgumentParser.h"
#import "SJLogUtils.h"

@implementation SJArgumentParser

/**
 * String
 */
+ (NSString * _Nullable)getStringFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key {
    if (args && [args isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dict = (NSDictionary *) args;
        if (key) {
            NSObject *obj = [dict objectForKey:key];
            if (obj) {
                if ([obj isKindOfClass:[NSString class]]) {
                    return (NSString *)obj;
                } else {
                    return [NSString stringWithFormat:@"%@", obj];
                }
            }
        }
    }
    return nil;
}

+ (NSString * _Nonnull)getStringFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key value:(NSString * _Nonnull)value {
    NSString *result = [SJArgumentParser getStringFromArgs:args key:key];
    if (result != nil) {
        return result;
    }
    return value;
}

/**
 * Boolean
 */
+ (BOOL)getBooleanFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key value:(BOOL)value {
    if (args && [args isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dict = (NSDictionary *) args;
        if (key) {
            NSObject *obj = [dict objectForKey:key];
            if (obj) {
                if ([obj isKindOfClass:[NSNumber class]]) {
                    return [(NSNumber *)obj boolValue];
                } else if ([obj isKindOfClass:[NSString class]]) {
                    if ([@"true" isEqual:obj] || [@"YES" isEqual:obj]) {
                        return YES;
                    } else if ([@"false" isEqual:obj] || [@"NO" isEqual:obj]) {
                        return NO;
                    }
                }
            }
        }
    }
    return value;
}

/**
 * Integer
 */
+ (NSInteger)getIntegerFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key value:(NSInteger)value {
    @try {
        if (args && [args isKindOfClass:[NSDictionary class]]) {
            NSDictionary *dict = (NSDictionary *) args;
            if (key) {
                NSObject *obj = [dict objectForKey:key];
                if (obj) {
                    if ([obj isKindOfClass:[NSNumber class]]) {
                        return [(NSNumber *)obj integerValue];
                    } else if ([obj isKindOfClass:[NSString class]]) {
                        NSString *str = (NSString *)obj;
                        if ([str length] > 0) {
                            return [str integerValue];
                        }
                    }
                }
            }
        }
    } @catch (NSException *exception) {
        NSString *msg = [NSString stringWithFormat:@"getInteger, key:%@", key];
        [SJLogUtils logI:msg extra:@"" tag:@"SJArgumentParser"];
    }
    return value;
}

/**
 * Float
 */
+ (CGFloat)getFloatFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key value:(double)value {
    if (args && [args isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dict = (NSDictionary *) args;
        if (key) {
            NSObject *obj = [dict objectForKey:key];
            if (obj) {
                if ([obj isKindOfClass:[NSNumber class]]) {
                    return (CGFloat)[(NSNumber *)obj doubleValue];
                } else if ([obj isKindOfClass:[NSString class]]) {
                    return (CGFloat)[(NSString *)obj doubleValue];
                }
            }
        }
    }
    return value;
}

/**
 * Dictionary
 */
+ (NSDictionary * _Nullable)getDictionaryFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key {
    if (args && [args isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dict = (NSDictionary *) args;
        if (key) {
            NSObject *obj = [dict objectForKey:key];
            if (obj) {
                if ([obj isKindOfClass:[NSDictionary class]]) {
                    return (NSDictionary *)obj;
                }
            }
        }
    }
    return nil;
}

/**
 * Array
 */
+ (NSArray * _Nullable)getArrayFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key {
    if (args && [args isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dict = (NSDictionary *) args;
        if (key) {
            NSObject *obj = [dict objectForKey:key];
            if (obj) {
                if ([obj isKindOfClass:[NSArray class]]) {
                    return (NSArray *)obj;
                }
            }
        }
    }
    return nil;
}

/**
 * String to Boolean
 */
+ (BOOL)booleanFromString:(NSString *)str value:(BOOL)value {
    if (str && [str isKindOfClass:[NSString class]]) {
        NSString *lowercase = [str lowercaseString];
        if ([lowercase isEqualToString:@"true"] || [lowercase isEqualToString:@"yes"] || [lowercase isEqualToString:@"on"]) {
            return YES;
        } else if ([lowercase isEqualToString:@"false"] || [lowercase isEqualToString:@"no"] || [lowercase isEqualToString:@"off"]) {
            return NO;
        }
    }
    return value;
}

@end
