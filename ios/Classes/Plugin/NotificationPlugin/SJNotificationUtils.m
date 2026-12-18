//
//  SJNotificationUtils.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/06.
//

#import "SJNotificationUtils.h"
#import "SJLogUtils.h"

@interface SJNotificationUtils()

@property (nonatomic, strong) NSPointerArray *delegateList;

@end

@implementation SJNotificationUtils

+ (instancetype)shared {
    static SJNotificationUtils *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        instance = [[[self class] alloc] init];
    });
    return instance;
}

#pragma mark - Plugin Delegate

- (NSPointerArray *)delegateList {
    if (_delegateList == nil) {
        _delegateList = [NSPointerArray weakObjectsPointerArray];
    }
    return _delegateList;
}

- (void)addPluginDelegate:(id<SJNotificationPluginDelegate>)delegate {
    [SJMainThread sync:^{
        if (delegate) {
            [self.delegateList addPointer:(void *)delegate];
        }
    }];
}

#pragma mark - <SJNotificationPluginDelegate>

- (void)sendNotification:(NSString *)name info:(NSDictionary *)info {
    [SJMainThread sync:^{
        // Check
        if (name == nil || name.length == 0) {
            return;
        }
        
        // Send notification to Flutter
        [self.delegateList compact];
        if (self.delegateList.count > 1) {
            [SJLogUtils logD:[NSString stringWithFormat:@"delegateList.count=%@", @(self.delegateList.count)] extra:nil tag:@"SJNotificationUtils"];
        }
        for (id<SJNotificationPluginDelegate> delegate in self.delegateList) {
            if (delegate && [delegate respondsToSelector:@selector(sendNotification:info:)]) {
                [delegate sendNotification:name info:info];
            }
        }
        
        // Send notification to Native
        [[NSNotificationCenter defaultCenter] postNotificationName:name object:nil userInfo:info];
    }];
}

@end
