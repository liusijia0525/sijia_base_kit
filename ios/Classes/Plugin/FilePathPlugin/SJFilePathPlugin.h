//
//  SJFilePathPlugin.h
//  sijia_base_kit
//
//  Created by Sijia on 2023/3/20.
//

#import <Foundation/Foundation.h>
#import "SJFlutterPlugin.h"

NS_ASSUME_NONNULL_BEGIN

@interface SJFilePathPlugin : SJFlutterPlugin

+ (NSString * _Nullable)getFileDirectory:(NSSearchPathDirectory)directory;

@end

NS_ASSUME_NONNULL_END
