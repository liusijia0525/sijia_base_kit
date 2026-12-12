//
//  SJObjectDeepCopy.m
//  sijia_base_kit
//
//  Created by Sijia on 2026/11/24.
//

#import "SJObjectDeepCopy.h"

static id SJDeepCopyValue(id object, NSMapTable<id, id> *copies) {
    if (object == nil) {
        return nil;
    }
    
    id existing = [copies objectForKey:object];
    if (existing != nil) {
        return existing;
    }
    
    // Register containers before visiting their children so cycles stop at the new container.
    if ([object isKindOfClass:NSDictionary.class]) {
        NSDictionary *source = object;
        NSMutableDictionary *copy = [NSMutableDictionary dictionaryWithCapacity:source.count];
        [copies setObject:copy forKey:object];
        for (id<NSCopying> key in source) {
            id<NSCopying> copiedKey = SJDeepCopyValue(key, copies);
            copy[copiedKey] = SJDeepCopyValue(source[key], copies);
        }
        return copy;
    }
    
    if ([object isKindOfClass:NSArray.class]) {
        NSArray *source = object;
        NSMutableArray *copy = [NSMutableArray arrayWithCapacity:source.count];
        [copies setObject:copy forKey:object];
        for (id value in source) {
            [copy addObject:SJDeepCopyValue(value, copies)];
        }
        return copy;
    }
    
    if ([object isKindOfClass:NSOrderedSet.class]) {
        NSOrderedSet *source = object;
        NSMutableOrderedSet *copy = [NSMutableOrderedSet orderedSetWithCapacity:source.count];
        [copies setObject:copy forKey:object];
        for (id value in source) {
            [copy addObject:SJDeepCopyValue(value, copies)];
        }
        return copy;
    }
    
    if ([object isKindOfClass:NSSet.class]) {
        NSSet *source = object;
        NSMutableSet *copy = [NSMutableSet setWithCapacity:source.count];
        [copies setObject:copy forKey:object];
        for (id value in source) {
            [copy addObject:SJDeepCopyValue(value, copies)];
        }
        return copy;
    }
    
    // Mutable Foundation leaves (NSString/NSData, for example) become independent snapshots.
    // Custom NSCopying implementations control their own internal copy semantics.
    id copy = [object conformsToProtocol:@protocol(NSCopying)] ? [object copy] : object;
    [copies setObject:copy forKey:object];
    return copy;
}

@implementation SJObjectDeepCopy

+ (id)deepCopy:(id)object {
    // Pointer identity distinguishes equal-but-separate objects and avoids hashing cyclic graphs.
    NSMapTable<id, id> *copies = [NSMapTable mapTableWithKeyOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPointerPersonality valueOptions:NSPointerFunctionsStrongMemory];
    return SJDeepCopyValue(object, copies);
}

@end
