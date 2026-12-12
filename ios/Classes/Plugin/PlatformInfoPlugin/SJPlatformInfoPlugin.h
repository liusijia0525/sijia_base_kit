//
//  SJPlatformInfoPlugin.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import <Foundation/Foundation.h>
#import "SJFlutterPlugin.h"

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Delegate

@protocol SJPlatformInfoPluginDelegate <NSObject>

- (void)appEnterBackground;
- (void)appEnterForeground;

@end

@interface SJPlatformInfoPlugin : SJFlutterPlugin <SJPlatformInfoPluginDelegate>

@end

NS_ASSUME_NONNULL_END
