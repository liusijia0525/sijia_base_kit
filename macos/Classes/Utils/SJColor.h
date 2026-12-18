//
//  SJColor.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/27.
//

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#define MyColor UIColor
#else
#import <AppKit/AppKit.h>
#define MyColor NSColor
#endif


NS_ASSUME_NONNULL_BEGIN

@interface SJColor : NSObject

+ (MyColor * _Nullable)colorWithHex:(UInt32)hex;
+ (MyColor * _Nullable)colorWithHex:(UInt32)hex andAlpha:(CGFloat)alpha;
+ (MyColor * _Nullable)colorWithString:(NSString * _Nonnull)str;

@end

NS_ASSUME_NONNULL_END
