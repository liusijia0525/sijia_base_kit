//
//  SJJsonHelper.m
//  sijia_base_kit
//
//  Created by Sijia on 2023/3/8.
//

#import "SJJsonHelper.h"

@implementation SJJsonHelper

#pragma mark - toJson

+ (NSString * _Nullable)toJsonString:(NSDictionary * _Nullable)dict {
    NSString *jsonString = nil;
    if (dict && [NSJSONSerialization isValidJSONObject:dict]) {
        NSError *error = nil;
        NSData *jsonData = [NSJSONSerialization dataWithJSONObject:dict options:0 error:&error];
        jsonString = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
        if (error) {
            NSLog(@"toJsonString:: error=%@, dict=%@", error, dict);
        }
    }
    return jsonString;
}

@end
