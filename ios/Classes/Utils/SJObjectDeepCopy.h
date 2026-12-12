//
//  SJObjectDeepCopy.h
//  sijia_base_kit
//
//  Created by Sijia on 2026/11/24.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SJObjectDeepCopy : NSObject

+ (nullable id)deepCopy:(nullable id)object NS_SWIFT_NAME(deepCopy(_:));

@end

NS_ASSUME_NONNULL_END
