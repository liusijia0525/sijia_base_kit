//
//  SJNetworkUtils.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/06.
//

#import "SJNetworkUtils.h"

@interface SJNetworkUtils()

@property (nonatomic, strong) NSPointerArray *delegateList;

@end

@implementation SJNetworkUtils

+ (instancetype)shared {
    static SJNetworkUtils *instance;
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

- (void)addPluginDelegate:(id<SJNetworkPluginDelegate>)delegate {
    if (delegate) {
        [self.delegateList addPointer:(void *)delegate];
    }
}

#pragma mark - <SJNetworkPluginDelegate>

// networkState: 0=网络异常, 1=未知, 2=wifi , 3=蜂窝
- (void)onNetworkChanged:(BOOL)isAvailable networkState:(NSInteger)networkState {
    [self.delegateList compact];
    for (id<SJNetworkPluginDelegate> delegate in self.delegateList) {
        if (delegate && [delegate respondsToSelector:@selector(onNetworkChanged:networkState:)]) {
            [delegate onNetworkChanged:isAvailable networkState:networkState];
        }
    }
}

@end
