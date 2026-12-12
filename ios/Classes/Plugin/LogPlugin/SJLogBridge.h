//
//  SJLogBridge.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Block

@class SJLogDO;
typedef void (^SJLogBlock)(SJLogDO * _Nonnull log);
typedef void (^SJUserTrackBlock)(NSString * _Nonnull event, NSDictionary * _Nonnull extra, NSDictionary * _Nonnull config);

#pragma mark - Bridge

@interface SJLogBridge : NSObject

@property (nonatomic, copy) SJLogBlock log;
@property (nonatomic, copy) SJUserTrackBlock ut;

+ (instancetype)shared;

@end

#pragma mark - DO

typedef NS_ENUM(NSInteger, SJLogLevel) {
    SJLogDebug = 0,  // 开发包
    SJLogInfo = 1,   // 本地
    SJLogError = 2,  // 上传
};

@interface SJLogDO : NSObject

@property (nonatomic, assign) SJLogLevel level;
@property (nonatomic, copy) NSString *msg;
@property (nonatomic, copy) NSString *extra;
@property (nonatomic, copy) NSString *tag;
@property (nonatomic, copy) NSString *tag1;
@property (nonatomic, copy) NSString *tag2;
@property (nonatomic, copy) NSString *tag3;

@end

NS_ASSUME_NONNULL_END
