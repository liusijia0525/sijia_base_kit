//
//  SJFileStorageManager.m
//  sijia_base_kit
//
//  Created by Sijia on 2023/11/17.
//

#import "SJFileStorageManager.h"
#import "SJLogUtils.h"
#import "SJJsonHelper.h"

@interface SJFileStorageManager()

@property (nonatomic, strong) NSMutableDictionary<NSString *, SJFileStorageModuleConfig *> *moduleConfigDict;
@property (nonatomic, strong) NSTimer *cleanTimer;

@end

@implementation SJFileStorageManager

#pragma mark - instance

+ (instancetype)shared {
    static SJFileStorageManager *instance;
    static dispatch_once_t       once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

#pragma mark - init

- (instancetype)init {
    self = [super init];
    if (self) {
        _enable = YES;
        [self.cleanTimer setFireDate:[NSDate dateWithTimeIntervalSinceNow:60.0f]]; // 60秒
    }
    return self;
}

- (NSMutableDictionary *)moduleConfigDict {
    if (_moduleConfigDict == nil) {
        _moduleConfigDict = [NSMutableDictionary dictionary];
    }
    return _moduleConfigDict;
}

- (NSTimer *)cleanTimer {
    if (_cleanTimer == nil) {
        _cleanTimer = [NSTimer timerWithTimeInterval:15.0f * 60 // 15分钟
                                              target:self
                                            selector:@selector(cleanTask)
                                            userInfo:nil
                                             repeats:YES];
        [[NSRunLoop mainRunLoop] addTimer:_cleanTimer forMode:NSDefaultRunLoopMode];
    }
    return _cleanTimer;
}

- (void)cleanTask {
    if (self.enable) {
        [SJLogUtils logD:@"cleanTask" extra:nil tag:@"FileStorageManager"];
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            [self clean];
        });
    }
}

#pragma mark - 模块配置

- (void)initModuleConfig {
    // 工作目录
    SJFileStorageModuleConfig *work = [[SJFileStorageModuleConfig alloc] initWithFolderName:WORK_DIR_NAME // sijia
                                                                              folderMaxSize:(1024 * MB) // 1G
                                                                         fileExpirationTime:0]; // 不设置超时
    [self addModuleConfig:work];
    
    // 临时目录
    SJFileStorageModuleConfig *temp = [[SJFileStorageModuleConfig alloc] initWithFolderName:TEMP_DIR_NAME // sijia/cache
                                                                              folderMaxSize:(500 * MB) // 500M
                                                                         fileExpirationTime:(30 * DAY)]; // 30天
    [self addModuleConfig:temp];
}

- (void)addModuleConfig:(SJFileStorageModuleConfig * _Nonnull)config {
    if (config == nil) {
        [SJLogUtils logE:@"addConfig" extra:@"config is nil" tag:@"FileStorageManager"];
        return;
    }
    
    //
    NSString *moduleDir = [[self getModuleDir:config.folderName] stringByAppendingString:@"/"];
    BOOL isDirectory = NO;
    if (![[NSFileManager defaultManager] fileExistsAtPath:moduleDir isDirectory:&isDirectory]) {
        NSError *error = nil;
        if (![[NSFileManager defaultManager] createDirectoryAtPath:moduleDir withIntermediateDirectories:YES attributes:nil error:&error]) {
            if (error) {
                [SJLogUtils logE:@"addConfig" extra:[error localizedDescription] tag:@"FileStorageManager"];
            }
        }
    }
    
    //
    [self.moduleConfigDict setObject:config forKey:config.folderName];
}

#pragma mark - Dir

// 根目录
- (NSString * _Nonnull)getHomeDir {
    return NSHomeDirectory();
}

// Library 目录
- (NSString * _Nonnull)getLibraryDir {
    NSString *dir = [NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES) lastObject];;
    return dir;
}

// Library/Caches 目录
- (NSString * _Nonnull)getCachesDir {
    NSString *dir = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) lastObject];;
    return dir;
}

// Documents 目录
- (NSString * _Nonnull)getDocumentDir {
    NSString *dir = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) lastObject];;
    return dir;
}

- (NSString * _Nonnull)getModuleDir:(NSString *)moduleName {
    // Check
    if (moduleName == nil || moduleName.length == 0) {
        moduleName = TEMP_DIR_NAME;
    }
    
    // Module dir
    NSString *documentDir = [self getDocumentDir];
    NSString *moduleDir = [documentDir stringByAppendingPathComponent:moduleName];
    return moduleDir;
}

#pragma mark - 创建文件夹

- (BOOL)createDirectoryAtPath:(NSString * _Nonnull)absolutePath {
    BOOL isDirectory;
    if (![[NSFileManager defaultManager] fileExistsAtPath:absolutePath isDirectory:&isDirectory]) {
        if (isDirectory) {
            return [[NSFileManager defaultManager] createDirectoryAtPath:absolutePath withIntermediateDirectories:YES attributes:nil error:nil];
        }
    }
    return YES;
}

#pragma mark - 生成文件路径

- (NSString * _Nonnull)generateFilePath:(NSString * _Nullable)fileName {
    return [self generateFilePath:fileName moduleName:nil];
}

- (NSString * _Nonnull)generateFilePath:(NSString * _Nullable)fileName moduleName:(NSString * _Nullable)moduleName {
    //
    if (fileName == nil || fileName.length == 0) {
        NSTimeInterval fSince1970 = [[NSDate date] timeIntervalSince1970] * 1000;
        uint32_t random = arc4random_uniform(1000);
        fileName = [NSString stringWithFormat:@"%.f_%03d",fSince1970, random];
    }
    //
    NSString *moduleDir = [self getModuleDir:moduleName];
    NSString *filePath = [moduleDir stringByAppendingPathComponent:fileName];
    if ([filePath hasPrefix:@"file:///"]) {
        filePath = [filePath substringFromIndex:7];
    } else if ([filePath hasPrefix:@"file://"]) {
        filePath = [filePath substringFromIndex:6];
    }
    return filePath;
}

#pragma mark - 删除文件

- (BOOL)removeFilePath:(NSString *)filePath {
    if (filePath == nil || filePath.length == 0) {
        return NO;
    }
    //
    if ([filePath hasPrefix:@"file:///"]) {
        filePath = [filePath substringFromIndex:7];
    } else if ([filePath hasPrefix:@"file://"]) {
        filePath = [filePath substringFromIndex:6];
    }
    //
    NSString *home = NSHomeDirectory();
    if (![filePath hasPrefix:home]) {
        filePath = [home stringByAppendingPathComponent:filePath];
    }
    //
    BOOL exist = [[NSFileManager defaultManager] fileExistsAtPath:filePath];
    if (exist) {
        NSError *error;
        BOOL succeed = [[NSFileManager defaultManager] removeItemAtPath:filePath error:&error];
        if (!succeed) {
            NSMutableString * extra = [NSMutableString string];
            [extra appendFormat:@"filePath=%@", filePath];
            [extra appendFormat:@"error=%@", [error localizedDescription]];
            [SJLogUtils logD:@"removeFilePath" extra:extra tag:@"FileStorageManager"];
            return NO;
        }
    }
    return YES;
}

#pragma mark - 清理文件夹

- (void)clean {
    NSMutableDictionary<NSString *, NSString *> *args = [NSMutableDictionary dictionary];
    for (NSString *key in self.moduleConfigDict.allKeys) {
        SJFileStorageModuleConfig *config = self.moduleConfigDict[key];
        // 模块路径
        NSString *moduleDir = [self getModuleDir:config.folderName];
        if (moduleDir == nil || moduleDir.length == 0) {
            continue;
        }
        
        // 清理模块
        [self cleanModule:config];
        
        // 日志
        long long size = [SJFileStorageManager getFileSize:moduleDir];
        [args setObject:[SJFileStorageManager describedFileSize:size] forKey:moduleDir];
    }
    
    // 埋点统计
    // [SJLogUtils logD:@"sizeAfterClean" extra:[SJJsonHelper toJsonString:args] tag:@"FileStorageManager"];
}

- (void)cleanModule:(SJFileStorageModuleConfig *)config {
    NSString *moduleDir = [self getModuleDir:config.folderName];
    if (moduleDir == nil || moduleDir.length == 0) {
        return;
    }
    if (config == nil) {
        return;
    }
    
    BOOL isDirectory;
    if (![[NSFileManager defaultManager] fileExistsAtPath:moduleDir isDirectory:&isDirectory]) {
        return;
    }
    if (!isDirectory) {
        return;
    }
    
    // 大小（文件占用空间统计）
    long long usedSize = [SJFileStorageManager getFileSize:moduleDir];
    long long availableSize = config.folderMaxSize - usedSize;
    [self cleanDirectory:moduleDir availableSize:availableSize expirationTime:config.fileExpirationTime];
}

- (long long)cleanDirectory:(NSString *)dir
              availableSize:(long long)availableSize
             expirationTime:(long long)expirationTime {
    
    // 列表
    NSError *error = nil;
    NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:dir error:&error];
    if (error) {
        [SJLogUtils logI:@"cleanDirectory" extra:[error localizedDescription] tag:@"FileStorageManager"];
        return availableSize;
    }
    
    // 排序
    NSArray *sorted = [files sortedArrayUsingComparator:^NSComparisonResult(NSString *firstFileName, NSString *secondFileName) {
        // 文件完整路径
        NSString *firstFilePath = [dir stringByAppendingPathComponent:firstFileName];
        NSString *secondFilePath = [dir stringByAppendingPathComponent:secondFileName];
        
        // 获取文件信息
        NSDictionary *firstFileInfo = [[NSFileManager defaultManager] attributesOfItemAtPath:firstFilePath error:nil];
        NSDictionary *secondFileInfo = [[NSFileManager defaultManager] attributesOfItemAtPath:secondFilePath error:nil];
        
        // 获取文件修改时间
        NSDate *firstData = [firstFileInfo objectForKey:NSFileModificationDate];
        NSDate *secondData = [secondFileInfo objectForKey:NSFileModificationDate];
        return [firstData compare:secondData];
    }];
    
    // 删除（时间&空间）
    for (NSString *subFileName in sorted) {
        NSString *subFilePath = [dir stringByAppendingPathComponent:subFileName];
        
        // 忽略隐藏文件（文件夹）
        if ([subFileName hasPrefix:@"."]) {
            continue;
        }
        
        // 二级文件夹
        BOOL isDirectory;
        if ([[NSFileManager defaultManager] fileExistsAtPath:subFilePath isDirectory:&isDirectory]) {
            if (isDirectory) {
                availableSize += [self cleanDirectory:subFilePath availableSize:availableSize expirationTime:expirationTime];
                continue;
            }
        }
        
        // 获取文件信息
        NSError *error;
        NSDictionary *subFileInfo = [[NSFileManager defaultManager] attributesOfItemAtPath:subFilePath error:&error];
        if (error) {
            [self removeFilePath:subFilePath];
            continue;
        }
        if (subFileInfo == nil) {
            [self removeFilePath:subFilePath];
            continue;
        }
        NSDate *fileDate = [subFileInfo objectForKey:NSFileModificationDate];
        if (fileDate == nil || ![fileDate isKindOfClass:[NSDate class]]) {
            [self removeFilePath:subFilePath];
            continue;
        }
        NSNumber *fileSize = [subFileInfo objectForKey:NSFileSize];
        if (fileSize == nil || ![fileSize isKindOfClass:[NSNumber class]]) {
            [self removeFilePath:subFilePath];
            continue;
        }
        
        // 删除超期文件
        if (expirationTime > 0) {
            if ([[NSDate date] timeIntervalSince1970] - [fileDate timeIntervalSince1970] > expirationTime) {
                [self removeFilePath:subFilePath];
                availableSize += [fileSize longLongValue];
                continue;
            }
        }
        
        // 删除旧的文件
        if (availableSize < 0) {
            [self removeFilePath:subFilePath];
            availableSize += [fileSize longLongValue];
            continue;
        }
    }
    
    return availableSize;
}

#pragma mark - 文件大小

+ (UInt64)getFileSize:(NSString *)filePath {
    if (filePath == nil || filePath.length == 0) {
        return 0;
    }
    
    if ([filePath hasPrefix:@"file:///"]) {
        filePath = [filePath substringFromIndex:7];
    } else if ([filePath hasPrefix:@"file://"]) {
        filePath = [filePath substringFromIndex:6];
    }
    
    BOOL isDirectory;
    if (![[NSFileManager defaultManager] fileExistsAtPath:filePath isDirectory:&isDirectory]) {
        return 0;
    }
    
    if (isDirectory) {
        NSError *error = nil;
        NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:filePath error:&error];
        if (error) {
            [SJLogUtils logD:@"getFileSize.contentsOfDirectoryAtPath" extra:[error localizedDescription] tag:@"FileStorageManager"];
            return 0;
        }
        
        UInt64 size = 0;
        for (NSString *subFileName in files) {
            NSString *subFilePath = [filePath stringByAppendingPathComponent:subFileName];
            size += [SJFileStorageManager getFileSize:subFilePath];
        }
        return size;
    } else {
        NSError *error = nil;
        NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:filePath error:&error];
        if (error) {
            [SJLogUtils logD:@"getFileSize.attributesOfItemAtPath" extra:[error localizedDescription] tag:@"FileStorageManager"];
            return 0;
        }
        if (attributes) {
            NSNumber *size = [attributes objectForKey:NSFileSize];
            if (size) {
                return [size longLongValue];
            }
        }
    }
    return 0;
}

+ (NSString *)getFileSizeString:(NSString *)filePath {
    long long size = [SJFileStorageManager getFileSize:filePath];
    return [SJFileStorageManager describedFileSize:size];
}

+ (NSString *)describedFileSize:(long long)size {
    if (size < KB) {
        return [NSString stringWithFormat:@"%@B", @(size)];
    } else if (size < MB) {
        double f = (double) size / KB;
        return [NSString stringWithFormat:@"%.2fK", f];
    } else if (size < GB) {
        double f = (double) size / MB;
        return [NSString stringWithFormat:@"%.2fM", f];
    } else {
        double f = (double) size / GB;
        return [NSString stringWithFormat:@"%.2fG", f];
    }
}

@end
