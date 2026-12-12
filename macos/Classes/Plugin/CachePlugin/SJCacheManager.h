//
//  SJCacheManager.h
//  sijia_base_kit
//
//  Created by Sijia on 2023/3/29.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SJCacheManager : NSObject

@property (nonatomic, strong, readonly) NSMutableDictionary *caches;

+ (instancetype)shared;

@end

NS_ASSUME_NONNULL_END
