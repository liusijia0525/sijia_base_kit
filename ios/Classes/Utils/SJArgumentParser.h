//
//  SJArgumentParser.h
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/04.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SJArgumentParser : NSObject

/**
 * String
 */
+ (NSString * _Nullable)getStringFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key;
+ (NSString * _Nonnull)getStringFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key value:(NSString * _Nonnull)value;

/**
 * Boolean
 */
+ (BOOL)getBooleanFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key value:(BOOL)value;

/**
 * Integer
 */
+ (NSInteger)getIntegerFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key value:(NSInteger)value;

/**
 * Float
 */
+ (CGFloat)getFloatFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key value:(double)value;

/**
 * Dictionary
 */
+ (NSDictionary * _Nullable)getDictionaryFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key;

/**
 * Array
 */
+ (NSArray * _Nullable)getArrayFromArgs:(id _Nullable)args key:(NSString * _Nonnull)key;

/**
 * String to Boolean
 */
+ (BOOL)booleanFromString:(NSString * _Nonnull)str value:(BOOL)value;

@end

NS_ASSUME_NONNULL_END
