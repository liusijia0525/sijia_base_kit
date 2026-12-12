//
//  SJNetworkBridge.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark - request Block

@class SJNetworkResponseDO;
typedef void (^SJNetworkResponseBlock)(SJNetworkResponseDO *responseDO);

@class SJNetworkRequestDO;
typedef void (^SJNetworkRequestBlock)(SJNetworkRequestDO *requestDO, SJNetworkResponseBlock responseBlock);
typedef void (^SJNetworkCancelRequestIdBlock)(NSString *requestId);

#pragma mark - isAvailable Block

typedef BOOL (^SJNetworkAvailableBlock)(void);

#pragma mark - NetworkState Block
// 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
typedef NSInteger (^SJNetworkStateBlock)(void);

#pragma mark - Bridge

@interface SJNetworkBridge : NSObject

@property (nonatomic, copy) SJNetworkRequestBlock request;
@property (nonatomic, copy) SJNetworkCancelRequestIdBlock cancelRequestId;
@property (nonatomic, copy) SJNetworkAvailableBlock isAvailable;
@property (nonatomic, copy) SJNetworkStateBlock networkState; // 0=网络异常, 1=未知, 2=wifi , 3=蜂窝

+ (instancetype)shared;

@end

#pragma mark - RequestDO

@interface SJNetworkRequestDO : NSObject

@property (nonatomic, copy) NSString *requestId;
@property (nonatomic, copy) NSString *method;
@property (nonatomic, copy) NSString *url;
@property (nonatomic, strong) NSDictionary *body;
@property (nonatomic, strong) NSDictionary *headers;
@property (nonatomic, strong) NSDictionary *config;

@end

#pragma mark - ResponseDO

@interface SJNetworkResponseDO : NSObject

@property (nonatomic, copy)   NSString *code;
@property (nonatomic, copy)   NSString *error;
@property (nonatomic, strong) NSDictionary *data;

+ (SJNetworkResponseDO *)error:(NSString *)error;
+ (SJNetworkResponseDO *)data:(NSDictionary *)data;

- (NSDictionary *)toDictionary;

@end
NS_ASSUME_NONNULL_END
