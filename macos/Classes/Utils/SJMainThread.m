//
//  SJMainThread.m
//  sijia_base_kit
//
//  Created by Sijia on 2022/09/22.
//

#import "SJMainThread.h"

@implementation SJMainThread

+ (void)run:(dispatch_block_t)block {
    if (!block) {
        return;
    }
    if (NSThread.isMainThread) {
        block();
    } else {
        dispatch_async(dispatch_get_main_queue(), block);
    }
}

+ (void)sync:(dispatch_block_t)block {
    if (!block) {
        return;
    }
    if (NSThread.isMainThread) {
        block();
    } else {
        dispatch_sync(dispatch_get_main_queue(), block);
    }
}

@end
