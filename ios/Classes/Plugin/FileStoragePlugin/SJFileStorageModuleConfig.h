//
//  SJFileStorageModuleConfig.h
//  sijia_base_kit
//
//  Created by Sijia on 2023/11/17.
//

#import <Foundation/Foundation.h>

// 目录
#define WORK_DIR_NAME @"sijia"
#define TEMP_DIR_NAME @"sijia/cache"

// 计算常量
static const long KB = 1024;
static const long MB = 1024 * 1024;
static const long GB = 1024 * 1024 * 1024;

// 时间常量
static const long HOUR = 60 * 60;
static const long DAY = 24 * HOUR;

NS_ASSUME_NONNULL_BEGIN

@interface SJFileStorageModuleConfig : NSObject

@property (nonatomic, readonly, copy)   NSString *folderName;
@property (nonatomic, readonly, assign) long long folderMaxSize;
@property (nonatomic, readonly, assign) long long fileExpirationTime;

- (instancetype)initWithFolderName:(NSString * _Nonnull)folderName
                     folderMaxSize:(long long)folderMaxSize
                fileExpirationTime:(long long)fileExpirationTime;

@end

NS_ASSUME_NONNULL_END
