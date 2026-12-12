//
//  SJPlatformInfoBridge.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NSDictionary* _Nonnull (^SJGetPlatformInfoBlock)(void);
typedef NSDictionary* _Nonnull (^SJGetDeviceInfoBlock)(void);
typedef NSDictionary* _Nonnull (^SJGetUserInfoBlock)(void);
typedef void (^SJUpdateUserInfoBlock)(NSDictionary*);

@interface SJPlatformInfoBridge : NSObject

@property (nonatomic, copy) SJGetPlatformInfoBlock getPlatformInfo;
@property (nonatomic, copy) SJGetDeviceInfoBlock getDeviceInfo;
@property (nonatomic, copy) SJGetUserInfoBlock getUserInfo;
@property (nonatomic, copy) SJUpdateUserInfoBlock updateUserInfo;

+ (instancetype)shared;

@end

NS_ASSUME_NONNULL_END
