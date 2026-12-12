//
//  SJFlutterPluginRegister.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/22.
//

#import <Foundation/Foundation.h>

#if TARGET_OS_IPHONE
#import <Flutter/Flutter.h>
#else
#import <FlutterMacOS/FlutterMacOS.h>
#endif


NS_ASSUME_NONNULL_BEGIN

@interface SJFlutterPluginRegister : NSObject <FlutterPlugin>

@end

NS_ASSUME_NONNULL_END
