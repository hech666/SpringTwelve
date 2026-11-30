#import "HaogeSpringTwelveSettingsGuards.h"
#if !defined(HAOGE_SETTINGSGUARD_TESTING)
#import "HaogeSpringTwelveSwitches.h"
#import "HaogeSpringTwelvePreferences.h"
#import <UIKit/UIKit.h>
#else
extern BOOL haoge_springtwelve_settingsguard_testOn(NSString *key);
#define HaogeSpringTwelveOn haoge_springtwelve_settingsguard_testOn
#endif
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#if defined(HAOGE_SETTINGSGUARD_TESTING)
// The macOS regression executable supplies an Objective-C runtime replacement.
extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);
#else
#import <substrate.h>
#endif
#import <stdatomic.h>
#include <stdlib.h>
#include <string.h>

static atomic_bool haoge_springtwelve_settingsguard_repairEnabled = ATOMIC_VAR_INIT(false);
static atomic_bool haoge_springtwelve_settingsguard_updateEnabled = ATOMIC_VAR_INIT(false);
static NSMutableSet<NSString *> *haoge_springtwelve_settingsguard_guardInstalled;
static NSMutableDictionary<NSString *, NSValue *> *haoge_springtwelve_settingsguard_guardOriginals;
static NSObject *haoge_springtwelve_settingsguard_guardLock;

static BOOL haoge_springtwelve_settingsguard_repairIsEnabled(void) {
    return atomic_load_explicit(&haoge_springtwelve_settingsguard_repairEnabled, memory_order_relaxed);
}
static BOOL haoge_springtwelve_settingsguard_updateIsEnabled(void) {
    return atomic_load_explicit(&haoge_springtwelve_settingsguard_updateEnabled, memory_order_relaxed);
}

static NSArray<NSString *> *haoge_springtwelve_settingsguard_repairPropertyKeys(void) {
    return @[@"id", @"identifier", @"name", @"label", @"title", @"text",
             @"detailText", @"footerText", @"headerText", @"cellClass",
             @"headerCellClass", @"footerCellClass", @"url", @"URL", @"link"];
}
static NSArray<NSString *> *haoge_springtwelve_settingsguard_repairTerms(void) {
    return @[@"importantbatterymessage", @"important_battery", @"important battery message",
             @"batteryservicesuggestion", @"battery_service", @"battery service",
             @"servicerecommended", @"service_recommended", @"service recommended",
             @"nongenuinebattery", @"nongenuine_battery", @"non-genuine battery",
             @"batteryhealthunknown", @"battery_health_unknown", @"battery health unknown",
             @"battery not trusted", @"untrusted battery", @"recalibrat",
             @"plfollowupheadercell", @"plfollowupsecondaryheadercell",
             @"significantly degraded", @"unable to verify", @"unable to determine battery health",
             @"unable to determine if your iphone battery is a genuine apple part",
             @"genuine apple battery", @"battery authenticity",
             @"无法确定iphone电池是否为正品apple部件", @"无法确定 iphone 电池是否为正品 apple 部件",
             @"非正品apple部件", @"非正品 apple 部件", @"重要电池信息",
             @"电池健康状况显著下降", @"无法验证", @"无法确定电池健康状况",
             @"重新校准", @"建议维修"];
}
static NSArray<NSString *> *haoge_springtwelve_settingsguard_addItemAccessorKeys(void) {
    return @[@"applicationBundleID", @"clientIdentifier", @"containerPath",
             @"title", @"subtitle", @"localizedTitle"];
}
static NSArray<NSString *> *haoge_springtwelve_settingsguard_updatePropertyKeys(void) {
    return @[@"id", @"identifier", @"cellClass", @"cell", @"detail", @"bundle",
             @"url", @"URL", @"name", @"label", @"title"];
}
static NSArray<NSString *> *haoge_springtwelve_settingsguard_updatePropertyTerms(void) {
    return @[@"softwareupdate", @"software_update"];
}
static NSArray<NSString *> *haoge_springtwelve_settingsguard_updateNameTerms(void) {
    return @[@"ios", @"可用", @"available"];
}

static BOOL haoge_springtwelve_settingsguard_textContainsAny(NSString *text, NSArray<NSString *> *terms) {
    if (![text isKindOfClass:NSString.class] || text.length == 0) return NO;
    NSString *folded = text.lowercaseString;
    for (NSString *term in terms) {
        if ([folded rangeOfString:term.lowercaseString].location != NSNotFound) return YES;
    }
    return NO;
}

// Match string/URL/class values and nested Foundation containers without KVC.
// The depth cap also makes malformed cyclic object graphs harmless.
static BOOL haoge_springtwelve_settingsguard_valueContainsTerms(id value, NSArray<NSString *> *terms, NSUInteger depth) {
    if (!value || depth > 5) return NO;
    if (class_isMetaClass(object_getClass(value))) return haoge_springtwelve_settingsguard_textContainsAny(NSStringFromClass((Class)value), terms);
    if ([value isKindOfClass:NSString.class]) return haoge_springtwelve_settingsguard_textContainsAny(value, terms);
    if ([value isKindOfClass:NSURL.class]) return haoge_springtwelve_settingsguard_textContainsAny([value absoluteString], terms);
    if ([value isKindOfClass:NSAttributedString.class]) return haoge_springtwelve_settingsguard_textContainsAny([value string], terms);
    if ([value isKindOfClass:NSDictionary.class]) {
        for (id key in value) {
            if (haoge_springtwelve_settingsguard_valueContainsTerms(key, terms, depth + 1) ||
                haoge_springtwelve_settingsguard_valueContainsTerms(value[key], terms, depth + 1)) return YES;
        }
        return NO;
    }
    if ([value isKindOfClass:NSArray.class] || [value isKindOfClass:NSSet.class]) {
        for (id item in value) if (haoge_springtwelve_settingsguard_valueContainsTerms(item, terms, depth + 1)) return YES;
    }
    return NO;
}

static char haoge_springtwelve_settingsguard_typeCode(const char *type);
static BOOL haoge_springtwelve_settingsguard_hasObjectMethod(id object, SEL selector, NSUInteger arguments) {
    if (!object || ![object respondsToSelector:selector]) return NO;
    NSMethodSignature *signature = [object methodSignatureForSelector:selector];
    if (!signature || signature.numberOfArguments != arguments) return NO;
    char result = haoge_springtwelve_settingsguard_typeCode(signature.methodReturnType);
    if (arguments == 3 && haoge_springtwelve_settingsguard_typeCode([signature getArgumentTypeAtIndex:2]) != '@') return NO;
    return result == '@' || result == '#';
}
static id haoge_springtwelve_settingsguard_propertyValue(id object, NSString *key) {
    SEL selector = NSSelectorFromString(@"propertyForKey:");
    if (!haoge_springtwelve_settingsguard_hasObjectMethod(object, selector, 3)) return nil;
    @try {
        return ((id (*)(id, SEL, id))[object methodForSelector:selector])(object, selector, key);
    } @catch (__unused NSException *exception) {
        return nil;
    }
}
static id haoge_springtwelve_settingsguard_zeroArgumentValue(id object, SEL selector) {
    if (!haoge_springtwelve_settingsguard_hasObjectMethod(object, selector, 2)) return nil;
    @try { return ((id (*)(id, SEL))[object methodForSelector:selector])(object, selector); }
    @catch (__unused NSException *exception) { return nil; }
}
static NSString *haoge_springtwelve_settingsguard_identifier(id row) {
    id value = haoge_springtwelve_settingsguard_zeroArgumentValue(row, NSSelectorFromString(@"identifier"));
    return [value isKindOfClass:NSString.class] ? value : @"";
}
static BOOL haoge_springtwelve_settingsguard_isOwnNavigation(id row) {
    return [haoge_springtwelve_settingsguard_identifier(row) hasPrefix:@"com.haoge.settingsshelf.category."];
}

static BOOL haoge_springtwelve_settingsguard_repairRowMatches(id row) {
    if (!row) return NO;
    NSArray *terms = haoge_springtwelve_settingsguard_repairTerms();
    NSString *className = NSStringFromClass([row class]);
    if (haoge_springtwelve_settingsguard_textContainsAny(className, terms)) return YES;
    for (NSString *key in @[@"identifier", @"name"]) {
        if (haoge_springtwelve_settingsguard_valueContainsTerms(haoge_springtwelve_settingsguard_zeroArgumentValue(row, NSSelectorFromString(key)), terms, 0)) return YES;
    }
    for (NSString *key in haoge_springtwelve_settingsguard_repairPropertyKeys()) {
        if (haoge_springtwelve_settingsguard_valueContainsTerms(haoge_springtwelve_settingsguard_propertyValue(row, key), terms, 0)) return YES;
    }
    return NO;
}

static BOOL haoge_springtwelve_settingsguard_updateRowMatches(id row) {
    if (!row) return NO;
    NSArray *terms = haoge_springtwelve_settingsguard_updatePropertyTerms();
    for (NSString *key in haoge_springtwelve_settingsguard_updatePropertyKeys()) {
        if (haoge_springtwelve_settingsguard_valueContainsTerms(haoge_springtwelve_settingsguard_propertyValue(row, key), terms, 0)) return YES;
    }
    id name = haoge_springtwelve_settingsguard_zeroArgumentValue(row, NSSelectorFromString(@"name"));
    NSArray *nameTerms = haoge_springtwelve_settingsguard_updateNameTerms();
    return [name isKindOfClass:NSString.class] &&
        haoge_springtwelve_settingsguard_textContainsAny(name, @[nameTerms[0]]) &&
        haoge_springtwelve_settingsguard_textContainsAny(name, @[nameTerms[1], nameTerms[2]]);
}

static NSString *haoge_springtwelve_settingsguard_stringFromItemValue(id value) {
    if ([value isKindOfClass:NSString.class]) return value;
    if ([value isKindOfClass:NSURL.class]) return [value absoluteString];
    if (value && class_isMetaClass(object_getClass(value))) return NSStringFromClass((Class)value);
    return nil;
}
static id haoge_springtwelve_settingsguard_itemAccessorValue(id item, NSString *accessor) {
    SEL selector = NSSelectorFromString(accessor);
    if (!haoge_springtwelve_settingsguard_hasObjectMethod(item, selector, 2)) return nil;
    @try { return ((id (*)(id, SEL))[item methodForSelector:selector])(item, selector); }
    @catch (__unused NSException *exception) { return nil; }
}
static BOOL haoge_springtwelve_settingsguard_addItemMatches(id item) {
    NSArray *terms = haoge_springtwelve_settingsguard_repairTerms();
    if (haoge_springtwelve_settingsguard_valueContainsTerms(item, terms, 0) || haoge_springtwelve_settingsguard_repairRowMatches(item)) return YES;
    for (NSString *accessor in haoge_springtwelve_settingsguard_addItemAccessorKeys()) {
        NSString *text = haoge_springtwelve_settingsguard_stringFromItemValue(haoge_springtwelve_settingsguard_itemAccessorValue(item, accessor));
        if (haoge_springtwelve_settingsguard_textContainsAny(text, terms) ||
            haoge_springtwelve_settingsguard_textContainsAny(text, @[@"battery", @"电池"])) return YES;
    }
    return NO;
}

static BOOL haoge_springtwelve_settingsguard_isGroupRow(id row) {
    SEL selector = NSSelectorFromString(@"cellType");
    if (![row respondsToSelector:selector]) return NO;
    NSMethodSignature *signature = [row methodSignatureForSelector:selector];
    if (!signature || signature.numberOfArguments != 2 || !signature.methodReturnLength ||
        signature.methodReturnLength > sizeof(unsigned long long) ||
        !strchr("cCsSiIlLqQB", signature.methodReturnType[0])) return NO;
    NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
    invocation.target = row; invocation.selector = selector;
    unsigned long long result = 0;
    @try { [invocation invoke]; [invocation getReturnValue:&result]; }
    @catch (__unused NSException *exception) { return NO; }
    return result == 0;
}

NSArray *haoge_springtwelve_settingsguard_filterRows(NSArray *rows, BOOL repair, BOOL update) {
    if (![rows isKindOfClass:NSArray.class] || (!repair && !update)) return rows;
    NSMutableIndexSet *removals = [NSMutableIndexSet indexSet];
    for (NSUInteger i = 0; i < rows.count; ++i) {
        id row = rows[i];
        if (haoge_springtwelve_settingsguard_isOwnNavigation(row) || haoge_springtwelve_settingsguard_isGroupRow(row)) continue;
        if ((repair && haoge_springtwelve_settingsguard_repairRowMatches(row)) ||
            (update && haoge_springtwelve_settingsguard_updateRowMatches(row))) [removals addIndex:i];
    }
    // Remove a header only when its nonempty section consists entirely of
    // suppressed rows. Mixed sections keep their original header and footer.
    for (NSUInteger i = 0; i < rows.count; ++i) {
        if (haoge_springtwelve_settingsguard_isOwnNavigation(rows[i]) || !haoge_springtwelve_settingsguard_isGroupRow(rows[i])) continue;
        NSUInteger end = i + 1;
        while (end < rows.count && !haoge_springtwelve_settingsguard_isGroupRow(rows[end])) ++end;
        if (end > i + 1 && [removals countOfIndexesInRange:NSMakeRange(i + 1, end - i - 1)] == end - i - 1)
            [removals addIndex:i];
    }
    if (!removals.count) return rows;
    NSMutableArray *filtered = [rows mutableCopy];
    [filtered removeObjectsAtIndexes:removals];
    return [filtered copy];
}
static NSArray *haoge_springtwelve_settingsguard_guardRootRows(NSArray *rows) {
    return haoge_springtwelve_settingsguard_filterRows(rows, haoge_springtwelve_settingsguard_repairIsEnabled(), haoge_springtwelve_settingsguard_updateIsEnabled());
}

static char haoge_springtwelve_settingsguard_typeCode(const char *type) {
    if (!type) return '\0';
    while (strchr("rnNoORV", *type) && *type) ++type;
    return *type;
}
static char haoge_springtwelve_settingsguard_returnCode(Method method) {
    char *type = method_copyReturnType(method);
    char result = haoge_springtwelve_settingsguard_typeCode(type);
    free(type);
    return result;
}
static char haoge_springtwelve_settingsguard_argumentCode(Method method, unsigned int index) {
    char *type = method_copyArgumentType(method, index);
    char result = haoge_springtwelve_settingsguard_typeCode(type);
    free(type);
    return result;
}
static NSString *haoge_springtwelve_settingsguard_installKey(Class target, SEL selector) {
    return [NSString stringWithFormat:@"%p:%@", target, NSStringFromSelector(selector)];
}
// Registry keys include the actual hooked class/metaclass, not just a selector.
static IMP haoge_springtwelve_settingsguard_originalForSelector(id object, SEL selector) {
    @synchronized (haoge_springtwelve_settingsguard_guardLock) {
        for (Class cls = object_getClass(object); cls; cls = class_getSuperclass(cls)) {
            IMP original = haoge_springtwelve_settingsguard_guardOriginals[
                haoge_springtwelve_settingsguard_installKey(cls, selector)].pointerValue;
            if (original) return original;
        }
        return NULL;
    }
}

#define HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(TYPE, NAME) \
static TYPE NAME(id self, SEL command) { \
    if (haoge_springtwelve_settingsguard_repairIsEnabled()) return (TYPE)0; \
    IMP original = haoge_springtwelve_settingsguard_originalForSelector(self, command); \
    return original ? ((TYPE (*)(id, SEL))original)(self, command) : (TYPE)0; \
}
#define HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(TYPE, NAME) \
static TYPE NAME(id self, SEL command, id argument) { \
    if (haoge_springtwelve_settingsguard_repairIsEnabled()) return (TYPE)1; \
    IMP original = haoge_springtwelve_settingsguard_originalForSelector(self, command); \
    return original ? ((TYPE (*)(id, SEL, id))original)(self, command, argument) : (TYPE)0; \
}
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(signed char, haoge_springtwelve_settingsguard_status_c)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(unsigned char, haoge_springtwelve_settingsguard_status_C)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(short, haoge_springtwelve_settingsguard_status_s)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(unsigned short, haoge_springtwelve_settingsguard_status_S)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(int, haoge_springtwelve_settingsguard_status_i)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(unsigned int, haoge_springtwelve_settingsguard_status_I)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(long, haoge_springtwelve_settingsguard_status_l)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(unsigned long, haoge_springtwelve_settingsguard_status_L)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(long long, haoge_springtwelve_settingsguard_status_q)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(unsigned long long, haoge_springtwelve_settingsguard_status_Q)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK(bool, haoge_springtwelve_settingsguard_status_B)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(signed char, haoge_springtwelve_settingsguard_valid_c)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(unsigned char, haoge_springtwelve_settingsguard_valid_C)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(short, haoge_springtwelve_settingsguard_valid_s)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(unsigned short, haoge_springtwelve_settingsguard_valid_S)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(int, haoge_springtwelve_settingsguard_valid_i)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(unsigned int, haoge_springtwelve_settingsguard_valid_I)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(long, haoge_springtwelve_settingsguard_valid_l)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(unsigned long, haoge_springtwelve_settingsguard_valid_L)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(long long, haoge_springtwelve_settingsguard_valid_q)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(unsigned long long, haoge_springtwelve_settingsguard_valid_Q)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK(bool, haoge_springtwelve_settingsguard_valid_B)
#undef HAOGE_SPRINGTWELVE_SETTINGSGUARD_STATUS_HOOK
#undef HAOGE_SPRINGTWELVE_SETTINGSGUARD_VALID_HOOK

static IMP haoge_springtwelve_settingsguard_statusReplacement(char code) {
    switch (code) {
        case 'c': return (IMP)haoge_springtwelve_settingsguard_status_c;
        case 'C': return (IMP)haoge_springtwelve_settingsguard_status_C;
        case 's': return (IMP)haoge_springtwelve_settingsguard_status_s;
        case 'S': return (IMP)haoge_springtwelve_settingsguard_status_S;
        case 'i': return (IMP)haoge_springtwelve_settingsguard_status_i;
        case 'I': return (IMP)haoge_springtwelve_settingsguard_status_I;
        case 'l': return (IMP)haoge_springtwelve_settingsguard_status_l;
        case 'L': return (IMP)haoge_springtwelve_settingsguard_status_L;
        case 'q': return (IMP)haoge_springtwelve_settingsguard_status_q;
        case 'Q': return (IMP)haoge_springtwelve_settingsguard_status_Q;
        case 'B': return (IMP)haoge_springtwelve_settingsguard_status_B;
        default: return NULL;
    }
}
static IMP haoge_springtwelve_settingsguard_validReplacement(char code) {
    switch (code) {
        case 'c': return (IMP)haoge_springtwelve_settingsguard_valid_c;
        case 'C': return (IMP)haoge_springtwelve_settingsguard_valid_C;
        case 's': return (IMP)haoge_springtwelve_settingsguard_valid_s;
        case 'S': return (IMP)haoge_springtwelve_settingsguard_valid_S;
        case 'i': return (IMP)haoge_springtwelve_settingsguard_valid_i;
        case 'I': return (IMP)haoge_springtwelve_settingsguard_valid_I;
        case 'l': return (IMP)haoge_springtwelve_settingsguard_valid_l;
        case 'L': return (IMP)haoge_springtwelve_settingsguard_valid_L;
        case 'q': return (IMP)haoge_springtwelve_settingsguard_valid_q;
        case 'Q': return (IMP)haoge_springtwelve_settingsguard_valid_Q;
        case 'B': return (IMP)haoge_springtwelve_settingsguard_valid_B;
        default: return NULL;
    }
}

static id haoge_springtwelve_settingsguard_suggestionHook(id self, SEL command, id argument) {
    if (haoge_springtwelve_settingsguard_repairIsEnabled()) return nil;
    IMP original = haoge_springtwelve_settingsguard_originalForSelector(self, command);
    return original ? ((id (*)(id, SEL, id))original)(self, command, argument) : nil;
}
static id haoge_springtwelve_settingsguard_healthSpecifiersHook(id self, SEL command) {
    if (haoge_springtwelve_settingsguard_repairIsEnabled()) return nil;
    IMP original = haoge_springtwelve_settingsguard_originalForSelector(self, command);
    return original ? ((id (*)(id, SEL))original)(self, command) : nil;
}

static void haoge_springtwelve_settingsguard_addItemHook(id self, SEL command, id item) {
    if (haoge_springtwelve_settingsguard_repairIsEnabled() && haoge_springtwelve_settingsguard_addItemMatches(item)) return;
    IMP original = haoge_springtwelve_settingsguard_originalForSelector(self, command);
    if (original) ((void (*)(id, SEL, id))original)(self, command, item);
}

static BOOL haoge_springtwelve_settingsguard_signatureMatches(Method method, unsigned int arguments,
                                                   char returnCode, const char *arg2Code) {
    if (!method || method_getNumberOfArguments(method) != arguments ||
        haoge_springtwelve_settingsguard_returnCode(method) != returnCode) return NO;
    if (arg2Code && (arguments < 3 || haoge_springtwelve_settingsguard_argumentCode(method, 2) != *arg2Code)) return NO;
    return YES;
}
static BOOL haoge_springtwelve_settingsguard_installMethod(Class target, SEL selector, IMP replacement,
                                               unsigned int arguments, char expectedReturn,
                                               const char *arg2Type) {
    if (!target || !selector || !replacement) return NO;
    NSString *key = haoge_springtwelve_settingsguard_installKey(target, selector);
    @synchronized (haoge_springtwelve_settingsguard_guardLock) {
        if ([haoge_springtwelve_settingsguard_guardInstalled containsObject:key]) return YES;
        Method method = class_getInstanceMethod(target, selector);
        if (!haoge_springtwelve_settingsguard_signatureMatches(method, arguments, expectedReturn, arg2Type)) return NO;
        IMP prior = method_getImplementation(method), original = NULL;
        MSHookMessageEx(target, selector, replacement, &original);
        if (!original) original = prior;
        if (!original) return NO;
        haoge_springtwelve_settingsguard_guardOriginals[key] = [NSValue valueWithPointer:original];
        [haoge_springtwelve_settingsguard_guardInstalled addObject:key];
        return YES;
    }
}

static void haoge_springtwelve_settingsguard_installGuards(void) {
    // Called by the parent runtime after preference notifications, activation,
    // and bundle loads. Refresh every time; hook installation itself is idempotent.
    BOOL repair = HaogeSpringTwelveOn(@"suppressBatteryServiceWarnings");
    BOOL update = HaogeSpringTwelveOn(@"suppressSoftwareUpdatePrompt");
    atomic_store_explicit(&haoge_springtwelve_settingsguard_repairEnabled, repair, memory_order_relaxed);
    atomic_store_explicit(&haoge_springtwelve_settingsguard_updateEnabled, update, memory_order_relaxed);

    static dispatch_once_t once;
    dispatch_once(&once, ^{
        haoge_springtwelve_settingsguard_guardLock = [NSObject new];
        haoge_springtwelve_settingsguard_guardInstalled = [NSMutableSet set];
        haoge_springtwelve_settingsguard_guardOriginals = [NSMutableDictionary dictionary];
    });
    @synchronized (haoge_springtwelve_settingsguard_guardLock) {
        Class battery = NSClassFromString(@"BatteryUIResourceClass");
        Class batteryMeta = battery ? object_getClass(battery) : Nil;
        for (NSString *name in @[@"genuineBatteryStatus", @"getBatteryHealthServiceState"]) {
            SEL selector = NSSelectorFromString(name);
            Method method = batteryMeta ? class_getInstanceMethod(batteryMeta, selector) : NULL;
            char result = method ? haoge_springtwelve_settingsguard_returnCode(method) : '\0';
            IMP replacement = haoge_springtwelve_settingsguard_statusReplacement(result);
            haoge_springtwelve_settingsguard_installMethod(batteryMeta, selector, replacement, 2, result, NULL);
        }
        // BatteryUsageUI's observed ABI is +getBatteryServiceSuggestion
        // (@16@0:8), without an explicit argument. Keep the older spelling
        // separate: installing its three-argument IMP here would be unsafe.
        SEL suggestion = NSSelectorFromString(@"getBatteryServiceSuggestion");
        haoge_springtwelve_settingsguard_installMethod(batteryMeta, suggestion, (IMP)haoge_springtwelve_settingsguard_healthSpecifiersHook,
                                          2, '@', NULL);
        SEL legacySuggestion = NSSelectorFromString(@"getBatteryServiceSuggestion:");
        haoge_springtwelve_settingsguard_installMethod(batteryMeta, legacySuggestion, (IMP)haoge_springtwelve_settingsguard_suggestionHook,
                                          3, '@', "@");

        Class health = NSClassFromString(@"SystemHealthUI");
        SEL healthSpecs = NSSelectorFromString(@"getCurrentSystemHealthInfoSpecifiers");
        haoge_springtwelve_settingsguard_installMethod(health, healthSpecs, (IMP)haoge_springtwelve_settingsguard_healthSpecifiersHook,
                                          2, '@', NULL);
        for (NSString *name in @[@"isVaildCAA:", @"isValidCAA:"]) {
            SEL selector = NSSelectorFromString(name);
            Method method = health ? class_getInstanceMethod(health, selector) : NULL;
            char result = method ? haoge_springtwelve_settingsguard_returnCode(method) : '\0';
            IMP replacement = haoge_springtwelve_settingsguard_validReplacement(result);
            haoge_springtwelve_settingsguard_installMethod(health, selector, replacement, 3, result, "@");
        }

        Class group = NSClassFromString(@"FLGroupViewModelImpl");
        SEL addItem = NSSelectorFromString(@"addItem:");
        haoge_springtwelve_settingsguard_installMethod(group, addItem, (IMP)haoge_springtwelve_settingsguard_addItemHook,
                                          3, 'v', "@");
    }
}

// Root-list integration deliberately has no Grouping/Inventory/navigation dependency.
static Class haoge_springtwelve_settingsguard_rootClass;
static NSHashTable *haoge_springtwelve_settingsguard_roots;
static NSUInteger haoge_springtwelve_settingsguard_busy;
static BOOL haoge_springtwelve_settingsguard_reconciling;
static char haoge_springtwelve_settingsguard_stateKey;

static BOOL haoge_springtwelve_settingsguard_target(NSString *process, NSString *bundle) {
    return [process isEqualToString:@"Preferences"] && [bundle isEqualToString:@"com.apple.Preferences"];
}
static BOOL haoge_springtwelve_settingsguard_isRoot(id root) {
    return haoge_springtwelve_settingsguard_rootClass && [root isKindOfClass:haoge_springtwelve_settingsguard_rootClass];
}
static NSMutableDictionary *haoge_springtwelve_settingsguard_state(id root) {
    NSMutableDictionary *state = objc_getAssociatedObject(root, &haoge_springtwelve_settingsguard_stateKey);
    if (!state) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(root, &haoge_springtwelve_settingsguard_stateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [haoge_springtwelve_settingsguard_roots addObject:root];
    }
    return state;
}
// Full explicit-argument ABI verification, including native mutation APIs.
static BOOL haoge_springtwelve_settingsguard_methodABI(Method method, char result, const char *arguments) {
    if (!method || haoge_springtwelve_settingsguard_returnCode(method) != result ||
        method_getNumberOfArguments(method) != strlen(arguments) + 2) return NO;
    for (unsigned int i = 0; arguments[i]; ++i)
        if (haoge_springtwelve_settingsguard_argumentCode(method, i + 2) != arguments[i]) return NO;
    return YES;
}
static BOOL haoge_springtwelve_settingsguard_objectABI(id object, SEL selector, char result, const char *arguments) {
    return object && haoge_springtwelve_settingsguard_methodABI(class_getInstanceMethod(object_getClass(object), selector), result, arguments);
}
static BOOL haoge_springtwelve_settingsguard_boolCode(char code) {
    return code == 'c' || code == 'C' || code == 'B';
}
static BOOL haoge_springtwelve_settingsguard_booleanValue(id root, SEL selector, BOOL fallback) {
    Method method = class_getInstanceMethod(object_getClass(root), selector);
    if (!method || method_getNumberOfArguments(method) != 2) return fallback;
    char code = haoge_springtwelve_settingsguard_returnCode(method);
    IMP implementation = [root methodForSelector:selector];
    if (code == 'c') return ((signed char (*)(id, SEL))implementation)(root, selector) != 0;
    if (code == 'C') return ((unsigned char (*)(id, SEL))implementation)(root, selector) != 0;
    if (code == 'B') return ((bool (*)(id, SEL))implementation)(root, selector);
    return fallback;
}
static BOOL haoge_springtwelve_settingsguard_viewLoaded(id root) {
    // Unknown => never mutate a potentially live backing array.
    return haoge_springtwelve_settingsguard_booleanValue(root, NSSelectorFromString(@"isViewLoaded"), YES);
}
static BOOL haoge_springtwelve_settingsguard_transactionActive(id root) {
    if (!haoge_springtwelve_settingsguard_viewLoaded(root)) return NO;
    if (haoge_springtwelve_settingsguard_zeroArgumentValue(root, NSSelectorFromString(@"transitionCoordinator"))) return YES;
    id table = haoge_springtwelve_settingsguard_zeroArgumentValue(root, NSSelectorFromString(@"table"));
    if (!table) table = haoge_springtwelve_settingsguard_zeroArgumentValue(root, NSSelectorFromString(@"tableView"));
    return haoge_springtwelve_settingsguard_booleanValue(table, NSSelectorFromString(@"hasUncommittedUpdates"), NO);
}
static void haoge_springtwelve_settingsguard_schedule(id root);
static void haoge_springtwelve_settingsguard_reconcile(id root) {
    if (!haoge_springtwelve_settingsguard_isRoot(root) || haoge_springtwelve_settingsguard_busy) return;
    if (!haoge_springtwelve_settingsguard_repairIsEnabled() && !haoge_springtwelve_settingsguard_updateIsEnabled()) return;
    SEL remove = NSSelectorFromString(@"removeContiguousSpecifiers:animated:");
    Method method = class_getInstanceMethod(object_getClass(root), remove);
    char boolean = method && method_getNumberOfArguments(method) == 4 ? haoge_springtwelve_settingsguard_argumentCode(method, 3) : '\0';
    char arguments[] = {'@', boolean, '\0'};
    if (!haoge_springtwelve_settingsguard_boolCode(boolean) || !haoge_springtwelve_settingsguard_methodABI(method, 'v', arguments)) return;
    ++haoge_springtwelve_settingsguard_busy;
    haoge_springtwelve_settingsguard_reconciling = YES;
    @try {
        NSArray *current = [haoge_springtwelve_settingsguard_zeroArgumentValue(root, NSSelectorFromString(@"specifiers")) copy];
        if (![current isKindOfClass:NSArray.class]) return;
        NSArray *desired = haoge_springtwelve_settingsguard_guardRootRows(current);
        if (desired == current) return;
        NSMutableIndexSet *indices = [NSMutableIndexSet indexSet];
        NSUInteger next = 0;
        for (NSUInteger i = 0; i < current.count; ++i) {
            if (next < desired.count && current[i] == desired[next]) ++next;
            else [indices addIndex:i];
        }
        if (next != desired.count) return; // Only a stable-identity subsequence is legal.
        [indices enumerateRangesWithOptions:NSEnumerationReverse usingBlock:^(NSRange range, BOOL *stop) {
            (void)stop;
            NSArray *run = [current subarrayWithRange:range];
            IMP implementation = [root methodForSelector:remove];
            if (boolean == 'c') ((void (*)(id, SEL, id, signed char))implementation)(root, remove, run, 0);
            else if (boolean == 'C') ((void (*)(id, SEL, id, unsigned char))implementation)(root, remove, run, 0);
            else ((void (*)(id, SEL, id, bool))implementation)(root, remove, run, false);
        }];
    } @finally {
        haoge_springtwelve_settingsguard_reconciling = NO;
        --haoge_springtwelve_settingsguard_busy;
    }
}
// A notification never reloads synchronously inside a system UI transaction.
static void haoge_springtwelve_settingsguard_schedule(id root) {
    if (![NSThread isMainThread] || !haoge_springtwelve_settingsguard_isRoot(root)) return;
    NSMutableDictionary *state = haoge_springtwelve_settingsguard_state(root);
    if ([state[@"scheduled"] boolValue]) return;
    state[@"scheduled"] = @YES;
    __weak id weakRoot = root;
    dispatch_async(dispatch_get_main_queue(), ^{
        id strongRoot = weakRoot;
        state[@"scheduled"] = @NO;
        if (!strongRoot) return;
        if (haoge_springtwelve_settingsguard_busy || haoge_springtwelve_settingsguard_transactionActive(strongRoot)) {
            // Keep one outstanding item while a native table/navigation transaction
            // is active. Do not spin the main queue or lose an OFF restoration.
            state[@"scheduled"] = @YES;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                state[@"scheduled"] = @NO;
                haoge_springtwelve_settingsguard_schedule(weakRoot);
            });
            return;
        }
        if ([state[@"reload"] boolValue]) {
            SEL reload = NSSelectorFromString(@"reloadSpecifiers");
            if (!haoge_springtwelve_settingsguard_objectABI(strongRoot, reload, 'v', "")) return;
            state[@"reload"] = @NO;
            ++haoge_springtwelve_settingsguard_busy;
            @try { ((void (*)(id, SEL))[strongRoot methodForSelector:reload])(strongRoot, reload); }
            @finally { --haoge_springtwelve_settingsguard_busy; }
        }
        haoge_springtwelve_settingsguard_reconcile(strongRoot);
    });
}
static id haoge_springtwelve_settingsguard_specifiersHook(id self, SEL command) {
    IMP original = haoge_springtwelve_settingsguard_originalForSelector(self, command);
    NSArray *rows = original ? ((id (*)(id, SEL))original)(self, command) : nil;
    if (![NSThread isMainThread] || !haoge_springtwelve_settingsguard_isRoot(self) || ![rows isKindOfClass:NSArray.class]) return rows;
    (void)haoge_springtwelve_settingsguard_state(self);
    if (haoge_springtwelve_settingsguard_busy || haoge_springtwelve_settingsguard_reconciling) return rows;
    if (!haoge_springtwelve_settingsguard_repairIsEnabled() && !haoge_springtwelve_settingsguard_updateIsEnabled()) return rows;
    if (haoge_springtwelve_settingsguard_viewLoaded(self)) { haoge_springtwelve_settingsguard_schedule(self); return rows; }
    NSArray *filtered = haoge_springtwelve_settingsguard_guardRootRows(rows);
    if (filtered == rows) return rows;
    // Cold cache only: keep the getter and the host's cache identical. Live
    // tables must instead use the checked native reverse-range removal above.
    ++haoge_springtwelve_settingsguard_busy;
    @try {
        if ([rows isKindOfClass:NSMutableArray.class]) { [(NSMutableArray *)rows setArray:filtered]; return rows; }
        SEL setter = NSSelectorFromString(@"setSpecifiers:");
        if (haoge_springtwelve_settingsguard_objectABI(self, setter, 'v', "@")) {
            ((void (*)(id, SEL, id))[self methodForSelector:setter])(self, setter, filtered);
            return filtered;
        }
    } @finally { --haoge_springtwelve_settingsguard_busy; }
    haoge_springtwelve_settingsguard_schedule(self);
    return rows;
}

static void haoge_springtwelve_settingsguard_lifecycle(id self, SEL command) {
    IMP original = haoge_springtwelve_settingsguard_originalForSelector(self, command);
    ++haoge_springtwelve_settingsguard_busy;
    @try { if (original) ((void (*)(id, SEL))original)(self, command); }
    @finally { --haoge_springtwelve_settingsguard_busy; }
    haoge_springtwelve_settingsguard_schedule(self);
}
#define HAOGE_SPRINGTWELVE_SETTINGSGUARD_LIFECYCLE(TYPE, SUFFIX) \
static void haoge_springtwelve_settingsguard_lifecycle_##SUFFIX(id self, SEL command, TYPE flag) { \
    IMP original = haoge_springtwelve_settingsguard_originalForSelector(self, command); \
    ++haoge_springtwelve_settingsguard_busy; \
    @try { if (original) ((void (*)(id, SEL, TYPE))original)(self, command, flag); } \
    @finally { --haoge_springtwelve_settingsguard_busy; } \
    haoge_springtwelve_settingsguard_schedule(self); \
} \
static void haoge_springtwelve_settingsguard_insert_##SUFFIX(id self, SEL command, id rows, NSInteger index, TYPE flag) { \
    IMP original = haoge_springtwelve_settingsguard_originalForSelector(self, command); \
    ++haoge_springtwelve_settingsguard_busy; \
    @try { if (original) ((void (*)(id, SEL, id, NSInteger, TYPE))original)(self, command, rows, index, flag); } \
    @finally { --haoge_springtwelve_settingsguard_busy; } \
    haoge_springtwelve_settingsguard_schedule(self); \
}
HAOGE_SPRINGTWELVE_SETTINGSGUARD_LIFECYCLE(signed char, c)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_LIFECYCLE(unsigned char, C)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_LIFECYCLE(bool, B)
#undef HAOGE_SPRINGTWELVE_SETTINGSGUARD_LIFECYCLE

static void haoge_springtwelve_settingsguard_installRootMethod(Class cls, SEL selector, IMP replacement, char result, const char *arguments) {
    Method method = class_getInstanceMethod(cls, selector);
    if (!haoge_springtwelve_settingsguard_methodABI(method, result, arguments)) return;
    haoge_springtwelve_settingsguard_installMethod(cls, selector, replacement, (unsigned int)strlen(arguments) + 2, result, arguments[0] ? arguments : NULL);
}
static void haoge_springtwelve_settingsguard_installRootHooks(void) {
    if (![NSThread isMainThread]) return;
    if (!haoge_springtwelve_settingsguard_roots) haoge_springtwelve_settingsguard_roots = [NSHashTable weakObjectsHashTable];
    if (!haoge_springtwelve_settingsguard_rootClass) {
        for (NSString *name in @[@"PSUIPrefsListController", @"PrefsListController", @"PSGGeneralController"]) {
            Class cls = NSClassFromString(name);
            if (haoge_springtwelve_settingsguard_methodABI(class_getInstanceMethod(cls, NSSelectorFromString(@"specifiers")), '@', "") &&
                haoge_springtwelve_settingsguard_methodABI(class_getInstanceMethod(cls, NSSelectorFromString(@"reloadSpecifiers")), 'v', "")) {
                haoge_springtwelve_settingsguard_rootClass = cls;
                break;
            }
        }
    }
    Class cls = haoge_springtwelve_settingsguard_rootClass;
    if (!cls) return; // No once token around class lookup: late bundles retry this exact path.
    haoge_springtwelve_settingsguard_installRootMethod(cls, NSSelectorFromString(@"specifiers"), (IMP)haoge_springtwelve_settingsguard_specifiersHook, '@', "");
    for (NSString *name in @[@"reloadSpecifiers", @"refresh3rdPartyBundles"]) {
        haoge_springtwelve_settingsguard_installRootMethod(cls, NSSelectorFromString(name), (IMP)haoge_springtwelve_settingsguard_lifecycle, 'v', "");
    }
    for (NSString *name in @[@"viewWillAppear:", @"viewDidAppear:", @"insertMovedThirdPartySpecifiersAnimated:",
                            @"_insertContiguousSpecifiers:atIndex:animated:", @"insertContiguousSpecifiers:atIndex:animated:"]) {
        SEL selector = NSSelectorFromString(name);
        Method method = class_getInstanceMethod(cls, selector);
        BOOL insertion = [name containsString:@"atIndex:"];
        unsigned int booleanIndex = insertion ? 4 : 2;
        if (!method || method_getNumberOfArguments(method) != booleanIndex + 1) continue;
        char code = haoge_springtwelve_settingsguard_argumentCode(method, booleanIndex);
        if (!haoge_springtwelve_settingsguard_boolCode(code)) continue;
        char arguments[] = {code, '\0'};
        char insertionArguments[] = {'@', @encode(NSInteger)[0], code, '\0'};
        IMP replacement = NULL;
        if (insertion) {
            if (code == 'c') replacement = (IMP)haoge_springtwelve_settingsguard_insert_c;
            else if (code == 'C') replacement = (IMP)haoge_springtwelve_settingsguard_insert_C;
            else replacement = (IMP)haoge_springtwelve_settingsguard_insert_B;
        } else {
            if (code == 'c') replacement = (IMP)haoge_springtwelve_settingsguard_lifecycle_c;
            else if (code == 'C') replacement = (IMP)haoge_springtwelve_settingsguard_lifecycle_C;
            else replacement = (IMP)haoge_springtwelve_settingsguard_lifecycle_B;
        }
        haoge_springtwelve_settingsguard_installRootMethod(cls, selector, replacement, 'v', insertion ? insertionArguments : arguments);
    }
}
static void haoge_springtwelve_settingsguard_retry(void) {
    BOOL repair = haoge_springtwelve_settingsguard_repairIsEnabled();
    BOOL update = haoge_springtwelve_settingsguard_updateIsEnabled();
    haoge_springtwelve_settingsguard_installGuards();
    haoge_springtwelve_settingsguard_installRootHooks();
    BOOL changed = repair != haoge_springtwelve_settingsguard_repairIsEnabled() || update != haoge_springtwelve_settingsguard_updateIsEnabled();
    for (id root in haoge_springtwelve_settingsguard_roots.allObjects) {
        // Native reload discards a previously suppressed cold/live cache and
        // obtains original system data. Re-filtering old cache cannot restore OFF.
        if (changed) haoge_springtwelve_settingsguard_state(root)[@"reload"] = @YES;
        haoge_springtwelve_settingsguard_schedule(root);
    }
}

void haoge_springtwelve_settingsguard_start(void) {
#if defined(HAOGE_SETTINGSGUARD_TESTING)
    // UIKit host wiring is deliberately absent from the Foundation executable.
    // Tests exercise the same retry, actual replacements and native-list mocks.
    if (haoge_springtwelve_settingsguard_target(@"Preferences", @"com.apple.Preferences")) haoge_springtwelve_settingsguard_retry();
#else
    if (!haoge_springtwelve_settingsguard_target(NSProcessInfo.processInfo.processName, NSBundle.mainBundle.bundleIdentifier)) return;
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ haoge_springtwelve_settingsguard_start(); });
        return;
    }
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        // Subscribe before initializing/reading Config; then re-read next turn.
        // Config itself also closes its initial read/Darwin-registration window.
        for (NSNotificationName name in @[HaogeSpringTwelvePreferencesChanged, NSBundleDidLoadNotification, UIApplicationDidBecomeActiveNotification]) {
            [center addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                haoge_springtwelve_settingsguard_retry();
            }];
        }
        (void)[HaogeSpringTwelveConfig haoge_springtwelve_shared];
        haoge_springtwelve_settingsguard_retry();
        dispatch_async(dispatch_get_main_queue(), ^{ haoge_springtwelve_settingsguard_retry(); });
        for (NSUInteger i = 1; i <= 16; ++i)
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(i * 0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ haoge_springtwelve_settingsguard_retry(); });
    });
#endif
}
