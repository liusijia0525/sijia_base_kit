//
//  App4iOSLog.h
//  App4iOS
//
//  Created by Sijia on 2024/3/18.
//

#import <Foundation/Foundation.h>

// https://blog.csdn.net/tanhj/article/details/72526901

/* 日志等级 */
typedef NS_ENUM(NSUInteger, SJAppLogLevel) {
    SJAppLogLevelError  = 0,
    SJAppLogLevelInfo   = 1,
    SJAppLogLevelDebug  = 2,
};

@interface SJLog : NSObject

// 日志开关
@property (nonatomic, assign) BOOL enable;

// 日志等级
@property (nonatomic, assign) SJAppLogLevel level;

// 服务端环境
@property (nonatomic, copy) NSString *server;

#pragma mark - 单例

+ (instancetype)shared;

#pragma mark - Debug

+ (void)d:(NSString *)tag format:(NSString *)format, ... ;

+ (void)d:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag;

+ (void)d:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1;

+ (void)d:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2;

+ (void)d:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3;

+ (void)d:(NSString *)msg
    extra:(NSString *)extra
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3;

#pragma mark - Info

+ (void)i:(NSString *)tag format:(NSString *)format, ... ;

+ (void)i:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag;

+ (void)i:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1;

+ (void)i:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2;

+ (void)i:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3;

+ (void)i:(NSString *)msg
    extra:(NSString *)extra
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3;

#pragma mark - Error

+ (void)e:(NSString *)tag format:(NSString *)format, ... ;

+ (void)e:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag;

+ (void)e:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1;

+ (void)e:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2;

+ (void)e:(NSString *)msg
     dict:(NSDictionary *)dict
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3;

+ (void)e:(NSString *)msg
    extra:(NSString *)extra
      tag:(NSString *)tag
     tag1:(NSString *)tag1
     tag2:(NSString *)tag2
     tag3:(NSString *)tag3;

#pragma mark - send

+ (void)send:(NSString *)msg
        dict:(NSDictionary *)dict
       level:(SJAppLogLevel)level
         tag:(NSString *)tag
        tag1:(NSString *)tag1
        tag2:(NSString *)tag2
        tag3:(NSString *)tag3;

+ (void)send:(NSString *)msg
       extra:(NSString *)extra
       level:(SJAppLogLevel)level
         tag:(NSString *)tag
        tag1:(NSString *)tag1
        tag2:(NSString *)tag2
        tag3:(NSString *)tag3;

@end

/* 类名 */
#define CLASS_NAME NSStringFromClass([self class])

#define MyLog(level, tag, tag1, tag2, tag3, format, ...) \
do { \
if ([SJLog shared].enable && SJAppLogLevelInfo <= [SJLog shared].level) { \
NSString *message = [NSString stringWithFormat:format, ##__VA_ARGS__, nil]; \
[SJLog level:level \
tag:tag \
tag1:tag1 \
tag2:tag2 \
tag3:tag3 \
message:message]; \
} \
} while(0)



//
//[SJLog e:@"" format:@""]


/*打印日志样式*/


// NS日志样式
//#define LogE(fmt, ...) NSLog((@"%s(%d) >>> " fmt), __FUNCTION__, __LINE__, ##__VA_ARGS__);
//#define LogI(fmt, ...) NSLog((@"%s(%d) ==> " fmt), __FUNCTION__, __LINE__, ##__VA_ARGS__);
//#define LogD(fmt, ...) NSLog((@"%s(%d) --> " fmt), __FUNCTION__, __LINE__, ##__VA_ARGS__);
//#define MyLogE(fmt, ...) [MyLog logFlag:SJAppLogLevelError format:(@"%s >>> " fmt), __FUNCTION__, ##__VA_ARGS__];
//#define MyLogI(fmt, ...) [MyLog logFlag:SJAppLogLevelInfo format:(@"%s ==> " fmt), __FUNCTION__, ##__VA_ARGS__];
//#define MyLogD(fmt, ...) [MyLog logFlag:SJAppLogLevelDebug format:(@"%s --> " fmt), __FUNCTION__, ##__VA_ARGS__];
//MyNSLogInfo(@"%@%s__[line:%d]\n --> ", NSStringFromClass([self class]), __FUNCTION__, __LINE__);
//MyNSLogError(@"%@%s__[line:%d]\n ==> ", NSStringFromClass([self class]), __FUNCTION__, __LINE__);


