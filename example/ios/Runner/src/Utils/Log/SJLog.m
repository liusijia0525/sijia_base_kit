//
//  SJLog.m
//  App4iOS
//
//  Created by Sijia on 2024/3/18.
//

#import "SJLog.h"
#import <sijia_base_kit/SJJsonHelper.h>

@interface SJLog ()

@end

@implementation SJLog

#pragma mark - 单例

+ (instancetype)shared {
    static SJLog *instance = nil;
    static dispatch_once_t token;
    dispatch_once(&token, ^{
        instance = [[SJLog alloc] init];
    });
    return instance;
}

#pragma mark - init

- (instancetype)init {
    self = [super init];
    if (self) {
        // 开关，默认开启
        _enable = YES;
        
        // 日志等级
#if DEBUG
        _level = SJAppLogLevelDebug;
#else
        _level = SJAppLogLevelInfo;
#endif
        
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            //  MyLog(SJAppLogLevelError, @"0",@"1",@"2",@"3",@"a%@c",@"b");
            
            
            
            //
            //        [SJLog e:@"" tag1:@"" tag2:@"" tag3:@"" format:@""];
            //
            NSLog(@"");
        });
    }
    return self;
}

#pragma mark - Debug

+ (void)d:(NSString *)tag format:(NSString *)format, ... {
    if ([SJLog shared].enable && SJAppLogLevelDebug <= [SJLog shared].level) {
        if (format) {
            //
            va_list args;
            va_start(args, format);
            NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
            va_end(args);
            //
            [SJLog send:message extra:nil level:SJAppLogLevelDebug tag:tag tag1:nil tag2:nil tag3:nil];
        }
    }
}

+ (void)d:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag {
    if ([SJLog shared].enable && SJAppLogLevelDebug <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelDebug tag:tag tag1:@"" tag2:@"" tag3:@""];
    }
}

+ (void)d:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1{
    if ([SJLog shared].enable && SJAppLogLevelDebug <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelDebug tag:tag tag1:tag1 tag2:@"" tag3:@""];
    }
}

+ (void)d:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2 {
    if ([SJLog shared].enable && SJAppLogLevelDebug <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelDebug tag:tag tag1:tag1 tag2:tag2 tag3:@""];
    }
}

+ (void)d:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3 {
    if ([SJLog shared].enable && SJAppLogLevelDebug <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelDebug tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
    }
}

+ (void)d:(NSString *)msg
    extra:(NSString *)extra
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3 {
    if ([SJLog shared].enable && SJAppLogLevelDebug <= [SJLog shared].level) {
        [SJLog send:msg extra:extra level:SJAppLogLevelDebug tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
    }
}

#pragma mark - Info

+ (void)i:(NSString *)tag format:(NSString *)format, ... {
    if ([SJLog shared].enable && SJAppLogLevelInfo <= [SJLog shared].level) {
        if (format) {
            //
            va_list args;
            va_start(args, format);
            NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
            va_end(args);
            //
            [SJLog send:message extra:nil level:SJAppLogLevelInfo tag:tag tag1:nil tag2:nil tag3:nil];
        }
    }
}

+ (void)i:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag {
    if ([SJLog shared].enable && SJAppLogLevelInfo <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelInfo tag:tag tag1:@"" tag2:@"" tag3:@""];
    }
}

+ (void)i:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1 {
    if ([SJLog shared].enable && SJAppLogLevelInfo <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelInfo tag:tag tag1:tag1 tag2:@"" tag3:@""];
    }
}

+ (void)i:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2 {
    if ([SJLog shared].enable && SJAppLogLevelInfo <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelInfo tag:tag tag1:tag1 tag2:tag2 tag3:@""];
    }
}

+ (void)i:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3 {
    if ([SJLog shared].enable && SJAppLogLevelInfo <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelInfo tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
    }
}

+ (void)i:(NSString *)msg
    extra:(NSString *)extra
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3 {
    if ([SJLog shared].enable && SJAppLogLevelInfo <= [SJLog shared].level) {
        [SJLog send:msg extra:extra level:SJAppLogLevelInfo tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
    }
}

#pragma mark - Error

+ (void)e:(NSString *)tag format:(NSString *)format, ... {
    if ([SJLog shared].enable && SJAppLogLevelError <= [SJLog shared].level) {
        if (format) {
            //
            va_list args;
            va_start(args, format);
            NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
            va_end(args);
            //
            [SJLog send:message extra:nil level:SJAppLogLevelError tag:tag tag1:nil tag2:nil tag3:nil];
        }
    }
}

+ (void)e:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag {
    if ([SJLog shared].enable && SJAppLogLevelError <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelError tag:tag tag1:@"" tag2:@"" tag3:@""];
    }
}

+ (void)e:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1 {
    if ([SJLog shared].enable && SJAppLogLevelError <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelError tag:tag tag1:tag1 tag2:@"" tag3:@""];
    }
}

+ (void)e:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2 {
    if ([SJLog shared].enable && SJAppLogLevelError <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelError tag:tag tag1:tag1 tag2:tag2 tag3:@""];
    }
}

+ (void)e:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3 {
    if ([SJLog shared].enable && SJAppLogLevelError <= [SJLog shared].level) {
        [SJLog send:msg dict:dict level:SJAppLogLevelError tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
    }
}

+ (void)e:(NSString *)msg
    extra:(NSString *)extra
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3 {
    if ([SJLog shared].enable && SJAppLogLevelError <= [SJLog shared].level) {
        [SJLog send:msg extra:extra level:SJAppLogLevelError tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
    }
}

#pragma mark - log

+ (void)level:(SJAppLogLevel)level
          tag:(NSString *)tag
         tag1:(NSString *)tag1
         tag2:(NSString *)tag2
         tag3:(NSString *)tag3
       format:(NSString *)format, ... {
    if ([SJLog shared].enable && level <= [SJLog shared].level) {
        if (format) {
            //
            va_list args;
            va_start(args, format);
            NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
            va_end(args);
            //
            [SJLog send:message extra:nil level:level tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
        }
    }
}

#pragma mark - send

+ (void)send:(NSString *)msg
        dict:(NSDictionary *)dict
       level:(SJAppLogLevel)level
         tag:(NSString *)tag
        tag1:(NSString *)tag1
        tag2:(NSString *)tag2
        tag3:(NSString *)tag3 {
    NSString *extra = [SJJsonHelper toJsonString:dict];
    [SJLog send:msg extra:extra level:level tag:tag tag1:tag1 tag2:tag2 tag3:tag3];
}

+ (void)send:(NSString *)msg
       extra:(NSString *)extra
       level:(SJAppLogLevel)level
         tag:(NSString *)tag
        tag1:(NSString *)tag1
        tag2:(NSString *)tag2
        tag3:(NSString *)tag3 {
    if ([SJLog shared].enable && level <= [SJLog shared].level) {
        //mainThreadId = (uintptr_t)[NSThread mainThread];
        //currentThreadId = (uintptr_t)[NSThread currentThread];
        NSMutableString *str = [[NSMutableString alloc] init];
        switch (level) {
            case SJAppLogLevelError:
                [str appendString:@"[E]"];
                break;
            case SJAppLogLevelInfo:
                [str appendString:@"[I]"];
                break;
            case SJAppLogLevelDebug:
                [str appendString:@"[D]"];
                break;
            default:
                break;
        }
        if (tag && tag.length > 0) {
            [str appendFormat:@"[%@]", tag];
        }
        if (tag1 && tag1.length > 0) {
            [str appendFormat:@"[%@]", tag1];
        }
        if (tag2 && tag2.length > 0) {
            [str appendFormat:@"[%@]", tag2];
        }
        if (tag3 && tag3.length > 0) {
            [str appendFormat:@"[%@]", tag3];
        }
        if (extra && extra.length > 0) {
            NSLog(@"[SJLog]%@::%@ -=> extra:%@", str, msg, extra);
        } else {
            NSLog(@"[SJLog]%@::%@", str, msg);
        }
    }
}

@end
