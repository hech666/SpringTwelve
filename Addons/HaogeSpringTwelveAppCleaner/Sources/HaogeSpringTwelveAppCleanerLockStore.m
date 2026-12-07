#import "HaogeSpringTwelveAppCleanerInternal.h"
#import "HaogeSpringTwelvePaths.h"

NSString *const haoge_springtwelve_appcleaner_stateChanged = @"com.haoge.springtwelve.appcleaner.state-changed";

BOOL haoge_springtwelve_appcleaner_validIdentifier(id value) {
    BOOL stringType = [value isKindOfClass:NSString.class];
    if (!stringType) return NO;
    NSString *text = value;
    return haoge_springtwelve_appcleaner_policyIdentifier(stringType, text.UTF8String,
        [text lengthOfBytesUsingEncoding:NSUTF8StringEncoding]);
}

@implementation HaogeSpringTwelveAppCleanerLockStore
+ (instancetype)haoge_springtwelve_appcleaner_shared {
    NSAssert(NSThread.isMainThread, @"AppCleaner state must run on main");
    static HaogeSpringTwelveAppCleanerLockStore *store;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ store = [[self alloc] init]; });
    return store;
}
- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    haoge_springtwelve_appcleaner_locked = [NSMutableSet set];
    @try {
        NSString *preferences = haoge_springtwelve_preferencesPath();
        if (![preferences isKindOfClass:NSString.class] || !preferences.isAbsolutePath) return self;
        haoge_springtwelve_appcleaner_path = [[preferences stringByDeletingLastPathComponent]
            stringByAppendingPathComponent:@"com.haoge.springtwelve.appcleaner-state.plist"];
        NSError *error = nil;
        NSData *data = [NSData dataWithContentsOfFile:haoge_springtwelve_appcleaner_path options:0 error:&error];
        // fileExistsAtPath: cannot distinguish absent files from permission failures.
        if (!data && [error.domain isEqualToString:NSCocoaErrorDomain] &&
            (error.code == NSFileReadNoSuchFileError || error.code == NSFileNoSuchFileError)) {
            haoge_springtwelve_appcleaner_healthy = YES;
            return self;
        }
        id root = data ? [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable
                                                                  format:NULL error:&error] : nil;
        if (![root isKindOfClass:NSDictionary.class] ||
            ![root[@"version"] isKindOfClass:NSNumber.class] || ![root[@"version"] isEqual:@1] ||
            ![root[@"lockedBundleIdentifiers"] isKindOfClass:NSArray.class]) {
            NSLog(@"[com.haoge.springtwelve.appcleaner] Invalid/unreadable state; cleaning disabled (%@)", error);
            return self;
        }
        NSUInteger rejected = 0;
        for (id identifier in root[@"lockedBundleIdentifiers"]) {
            if (haoge_springtwelve_appcleaner_validIdentifier(identifier))
                [haoge_springtwelve_appcleaner_locked addObject:[identifier copy]];
            else rejected++;
        }
        if (!haoge_springtwelve_appcleaner_policyStateHealthy(YES,
                [root[@"lockedBundleIdentifiers"] count], [root[@"lockedBundleIdentifiers"] count] - rejected)) {
            NSLog(@"[com.haoge.springtwelve.appcleaner] Invalid state entries; original file preserved, cleaning/toggle disabled");
            [haoge_springtwelve_appcleaner_locked removeAllObjects];
            return self;
        }
        haoge_springtwelve_appcleaner_healthy = YES;
    } @catch (NSException *exception) {
        NSLog(@"[com.haoge.springtwelve.appcleaner] State load failed: %@", exception.name);
    }
    return self;
}
- (BOOL)haoge_springtwelve_appcleaner_ready { return haoge_springtwelve_appcleaner_healthy; }
- (BOOL)haoge_springtwelve_appcleaner_locked:(NSString *)identifier {
    // A broken store must never turn a previously protected app into an eligible victim.
    return !haoge_springtwelve_appcleaner_healthy ||
        [haoge_springtwelve_appcleaner_locked containsObject:identifier];
}
- (BOOL)haoge_springtwelve_appcleaner_toggle:(NSArray<NSString *> *)identifiers {
    if (!NSThread.isMainThread || !haoge_springtwelve_appcleaner_active() ||
        !haoge_springtwelve_appcleaner_healthy || !identifiers.count) return NO;
    @try {
        BOOL allLocked = YES;
        for (id identifier in identifiers) {
            if (!haoge_springtwelve_appcleaner_validIdentifier(identifier) ||
                [identifier caseInsensitiveCompare:@"com.apple.springboard"] == NSOrderedSame) return NO;
            if (![haoge_springtwelve_appcleaner_locked containsObject:identifier]) allLocked = NO;
        }
        NSMutableSet *next = [haoge_springtwelve_appcleaner_locked mutableCopy];
        for (NSString *identifier in identifiers) {
            if (allLocked) [next removeObject:identifier]; else [next addObject:identifier];
        }
        NSDictionary *root = @{@"version":@1, @"lockedBundleIdentifiers":[next.allObjects sortedArrayUsingSelector:@selector(compare:)]};
        NSError *error = nil;
        NSData *data = [NSPropertyListSerialization dataWithPropertyList:root format:NSPropertyListBinaryFormat_v1_0
                                                               options:0 error:&error];
        // Commit memory ONLY after the atomic file replacement succeeds. Failure retains old locks/UI.
        if (!data || ![data writeToFile:haoge_springtwelve_appcleaner_path options:NSDataWritingAtomic error:&error]) {
            NSLog(@"[com.haoge.springtwelve.appcleaner] Atomic state save failed; retained previous locks (%@)", error);
            return NO;
        }
        haoge_springtwelve_appcleaner_locked = next;
        @try {
            [NSNotificationCenter.defaultCenter postNotificationName:haoge_springtwelve_appcleaner_stateChanged object:self];
        } @catch (NSException *notificationError) {
            NSLog(@"[com.haoge.springtwelve.appcleaner] State saved; UI notification failed (%@)", notificationError.name);
        }
        return YES;
    } @catch (NSException *exception) {
        NSLog(@"[com.haoge.springtwelve.appcleaner] State save failed; retained previous locks (%@)", exception.name);
        return NO;
    }
}
@end
