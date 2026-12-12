//
//  SJFileStorageManager.h
//  sijia_base_kit
//
//  Created by Sijia on 2023/11/17.
//

#import <Foundation/Foundation.h>
#import "SJFileStorageModuleConfig.h"

NS_ASSUME_NONNULL_BEGIN

@interface SJFileStorageManager : NSObject

// 是否启用标记
@property (nonatomic, assign) BOOL enable;

// instance
+ (instancetype)shared;

// Module Config
- (void)initModuleConfig;
- (void)addModuleConfig:(SJFileStorageModuleConfig * _Nonnull)config;

// 目录
- (NSString * _Nonnull)getHomeDir;
- (NSString * _Nonnull)getLibraryDir;
- (NSString * _Nonnull)getCachesDir;
- (NSString * _Nonnull)getDocumentDir;
- (NSString * _Nonnull)getModuleDir:(NSString * _Nonnull)moduleName;
- (BOOL)createDirectoryAtPath:(NSString * _Nonnull)absolutePath;
- (NSString * _Nonnull)generateFilePath:(NSString * _Nullable)fileName;
- (NSString * _Nonnull)generateFilePath:(NSString * _Nullable)fileName moduleName:(NSString * _Nullable)moduleName;

#pragma mark - 文件大小
+ (UInt64)getFileSize:(NSString *)filePath;
+ (NSString *)getFileSizeString:(NSString *)filePath;
+ (NSString *)describedFileSize:(long long)size;

@end

NS_ASSUME_NONNULL_END
