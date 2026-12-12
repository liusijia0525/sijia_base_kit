//
//  SJFileStorageModuleConfig.m
//  sijia_base_kit
//
//  Created by Sijia on 2023/11/17.
//

#import "SJFileStorageModuleConfig.h"

@interface SJFileStorageModuleConfig()

@property (nonatomic, readwrite, copy)   NSString *folderName;
@property (nonatomic, readwrite, assign) long long folderMaxSize;
@property (nonatomic, readwrite, assign) long long fileExpirationTime;

@end

@implementation SJFileStorageModuleConfig

#pragma mark - init

- (instancetype)init {
    self = [super init];
    if (self) {
        // 目录名称
        self.folderName = TEMP_DIR_NAME;
        
        // 目录最大存储
        self.folderMaxSize = 200 * MB; // 200M
        
        // 目录文件过期时间
        self.fileExpirationTime = 30 * 24 * HOUR; // 30天
    }
    return self;
}

- (instancetype)initWithFolderName:(NSString * _Nonnull)folderName
                     folderMaxSize:(long long)folderMaxSize
                fileExpirationTime:(long long)fileExpirationTime {
    self = [super init];
    if (self) {
        // 目录名称
        self.folderName = folderName;
        
        // 目录最大存储
        self.folderMaxSize = folderMaxSize;
        
        // 目录文件过期时间
        self.fileExpirationTime = fileExpirationTime;
    }
    return self;
}

@end
