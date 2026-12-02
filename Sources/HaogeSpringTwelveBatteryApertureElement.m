#import "HaogeSpringTwelveBatteryApertureElement.h"
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>

// ABI source: the successful notification element, not a claim about an abstract
// system superclass. q = signed 64-bit layout/reason; d = alert duration.
@protocol HaogeSpringTwelveBatteryApertureInitABI
- (instancetype)initWithIdentifier:(id)identifier contentProvider:(id)provider;
@end

@interface HaogeSpringTwelveBatteryApertureIdentity : NSObject <NSCopying>
@property(nonatomic, copy, readonly) NSString *clientIdentifier;
@property(nonatomic, copy, readonly) NSString *elementIdentifier;
- (instancetype)haoge_springtwelve_initWithIdentifier:(NSString *)identifier __attribute__((objc_method_family(init)));
- (NSString *)uniqueElementIdentifier;
@end
@implementation HaogeSpringTwelveBatteryApertureIdentity
- (instancetype)haoge_springtwelve_initWithIdentifier:(NSString *)identifier {
    self = [super init];
    if (self) {
        _clientIdentifier = [@"com.haoge.springtwelve" copy];
        _elementIdentifier = [identifier copy];
    }
    return self;
}
- (NSString *)uniqueElementIdentifier { return _elementIdentifier; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
@end

@interface HaogeSpringTwelveBatteryApertureState : NSObject
@property(nonatomic, strong) HaogeSpringTwelveBatteryApertureIdentity *haoge_springtwelve_identity;
@property(nonatomic, strong) id haoge_springtwelve_provider;
@property(nonatomic) long long haoge_springtwelve_layout;
@property(nonatomic) NSTimeInterval haoge_springtwelve_duration;
@property(nonatomic) Class haoge_springtwelve_base;
@property(nonatomic) BOOL haoge_springtwelve_failed;
@end
@implementation HaogeSpringTwelveBatteryApertureState
@end

static char haoge_springtwelve_battery_state_key;
static Class haoge_springtwelve_battery_owned_class;
static HaogeSpringTwelveBatteryApertureState *haoge_springtwelve_state(id object) {
    return objc_getAssociatedObject(object, &haoge_springtwelve_battery_state_key);
}

static BOOL haoge_springtwelve_type(const char *actual, const char *expected) {
    if (!actual) return NO;
    while (*actual && strchr("rnNoORV", *actual)) ++actual;
    // Object class annotations do not change ABI. Blocks (@?) are not objects here.
    if (strcmp(expected, "@") == 0)
        return actual[0] == '@' && (actual[1] == '\0' || actual[1] == '"');
    return strcmp(actual, expected) == 0;
}
static BOOL haoge_springtwelve_signature(Method method, const char *encoding) {
    if (!method) return NO;
    NSMethodSignature *expected = [NSMethodSignature signatureWithObjCTypes:encoding];
    if (!expected || method_getNumberOfArguments(method) != expected.numberOfArguments) return NO;
    char *type = method_copyReturnType(method);
    BOOL good = haoge_springtwelve_type(type, expected.methodReturnType);
    free(type);
    for (NSUInteger i = 0; good && i < expected.numberOfArguments; ++i) {
        type = method_copyArgumentType(method, (unsigned int)i);
        good = haoge_springtwelve_type(type, [expected getArgumentTypeAtIndex:i]);
        free(type);
    }
    return good;
}
static BOOL haoge_springtwelve_matches(Class cls, const char *name, const char *encoding) {
    return haoge_springtwelve_signature(class_getInstanceMethod(cls, sel_registerName(name)), encoding);
}
static BOOL haoge_springtwelve_baseABI(Class base) {
    if (!base || class_isMetaClass(base)) return NO;
    Class ancestor = base;
    while (ancestor && ancestor != [NSObject class]) ancestor = class_getSuperclass(ancestor);
    return ancestor &&
        haoge_springtwelve_matches(base, "initWithIdentifier:contentProvider:", "@@:@@") &&
        haoge_springtwelve_matches(base, "setMinimumSupportedLayoutMode:", "v@:q") &&
        haoge_springtwelve_matches(base, "setPreferredLayoutMode:", "v@:q") &&
        haoge_springtwelve_matches(base, "setMaximumSupportedLayoutMode:", "v@:q") &&
        haoge_springtwelve_matches(base, "setLayoutMode:reason:", "v@:qq");
}
static BOOL haoge_springtwelve_getObject(id object, const char *name, id __strong *result) {
    SEL selector = sel_registerName(name);
    if (!object || !haoge_springtwelve_matches(object_getClass(object), name, "@@:")) return NO;
    *result = ((id (*)(id, SEL))objc_msgSend)(object, selector);
    return YES;
}
static BOOL haoge_springtwelve_providerValid(id provider) {
    if (!provider) return NO;
    const char *slots[] = { "leadingContentViewProvider", "minimalContentViewProvider", "primaryContentViewProvider",
                           "actionContentViewProvider", "secondaryContentViewProvider", "trailingContentViewProvider" };
    for (NSUInteger i = 0; i < sizeof(slots) / sizeof(slots[0]); ++i) {
        id slot = nil;
        if (!haoge_springtwelve_getObject(provider, slots[i], &slot)) return NO;
        if (!slot) { if (i < 3) return NO; else continue; }
        id view = nil;
        if (!haoge_springtwelve_getObject(slot, "providedView", &view) || !view) return NO;
    }
    return YES;
}

static id haoge_springtwelve_client(id self, SEL cmd) {
    (void)cmd; return haoge_springtwelve_state(self).haoge_springtwelve_identity.clientIdentifier;
}
static id haoge_springtwelve_identifier(id self, SEL cmd) {
    (void)cmd; return haoge_springtwelve_state(self).haoge_springtwelve_identity.elementIdentifier;
}
static id haoge_springtwelve_provider(id self, SEL cmd) {
    (void)cmd; return haoge_springtwelve_state(self).haoge_springtwelve_provider;
}
static long long haoge_springtwelve_layout(id self, SEL cmd) {
    (void)cmd; return haoge_springtwelve_state(self).haoge_springtwelve_layout;
}
static long long haoge_springtwelve_three(id self, SEL cmd) { (void)self; (void)cmd; return 3; }
static BOOL haoge_springtwelve_yes(id self, SEL cmd) { (void)self; (void)cmd; return YES; }
static BOOL haoge_springtwelve_no(id self, SEL cmd) { (void)self; (void)cmd; return NO; }
static double haoge_springtwelve_duration(id self, SEL cmd, double suggested) {
    (void)cmd; (void)suggested; return haoge_springtwelve_state(self).haoge_springtwelve_duration;
}
static void haoge_springtwelve_setMode(id self, SEL cmd, long long mode, long long reason) {
    (void)mode;
    HaogeSpringTwelveBatteryApertureState *state = haoge_springtwelve_state(self);
    Class base = state.haoge_springtwelve_base;
    if (!state || !haoge_springtwelve_matches(base, "setLayoutMode:reason:", "v@:qq")) {
        state.haoge_springtwelve_failed = YES;
        return;
    }
    state.haoge_springtwelve_layout = 3; // Nonresident policy: normalize every request to 3.
    struct objc_super superInfo = { .receiver = self, .super_class = base };
    ((void (*)(struct objc_super *, SEL, long long, long long))objc_msgSendSuper)(&superInfo, cmd, 3, reason);
}

typedef struct {
    const char *haoge_springtwelve_name;
    IMP haoge_springtwelve_imp;
    const char *haoge_springtwelve_encoding;
} HaogeSpringTwelveBatteryApertureMethod;

// Never accept a same-named foreign class, even if its superclass happens to match.
// Compare our own implementations as well: runtime replacement must fail closed.
static Class haoge_springtwelve_subclass(Class base) {
    @synchronized([HaogeSpringTwelveBatteryApertureState class]) {
        NSString *boolEncoding = [NSString stringWithFormat:@"%s@:", @encode(BOOL)];
        const char *boolTypes = boolEncoding.UTF8String;
        HaogeSpringTwelveBatteryApertureMethod methods[] = {
            { "clientIdentifier", (IMP)haoge_springtwelve_client, "@@:" },
            { "elementIdentifier", (IMP)haoge_springtwelve_identifier, "@@:" },
            { "uniqueElementIdentifier", (IMP)haoge_springtwelve_identifier, "@@:" },
            { "contentProvider", (IMP)haoge_springtwelve_provider, "@@:" },
            { "ContentProvider", (IMP)haoge_springtwelve_provider, "@@:" },
            { "layoutMode", (IMP)haoge_springtwelve_layout, "q@:" },
            { "minimumSupportedLayoutMode", (IMP)haoge_springtwelve_three, "q@:" },
            { "preferredLayoutMode", (IMP)haoge_springtwelve_three, "q@:" },
            { "maximumSupportedLayoutMode", (IMP)haoge_springtwelve_three, "q@:" },
            { "hasAlertBehavior", (IMP)haoge_springtwelve_yes, boolTypes },
            { "hasActivityBehavior", (IMP)haoge_springtwelve_no, boolTypes },
            { "isMinimalPresentationPossible", (IMP)haoge_springtwelve_no, boolTypes },
            { "isInteractiveDismissalEnabled", (IMP)haoge_springtwelve_yes, boolTypes },
            { "preferredAlertingDuration:", (IMP)haoge_springtwelve_duration, "d@:d" },
            { "setLayoutMode:reason:", (IMP)haoge_springtwelve_setMode, "v@:qq" }
        };
        const char *name = "HaogeSpringTwelvePrivateBatteryApertureElementV2";
        Class cls = objc_lookUpClass(name);
        BOOL existing = cls != Nil;
        if (existing && (cls != haoge_springtwelve_battery_owned_class || class_getSuperclass(cls) != base)) return Nil;
        if (!existing) cls = objc_allocateClassPair(base, name, 0);
        if (!cls) return Nil;
        BOOL good = YES;
        for (NSUInteger i = 0; good && i < sizeof(methods) / sizeof(methods[0]); ++i) {
            HaogeSpringTwelveBatteryApertureMethod entry = methods[i];
            SEL selector = sel_registerName(entry.haoge_springtwelve_name);
            Method inherited = class_getInstanceMethod(base, selector);
            if (inherited && !haoge_springtwelve_signature(inherited, entry.haoge_springtwelve_encoding)) { good = NO; break; }
            if (existing) {
                Method installed = class_getInstanceMethod(cls, selector);
                good = haoge_springtwelve_signature(installed, entry.haoge_springtwelve_encoding) &&
                    method_getImplementation(installed) == entry.haoge_springtwelve_imp;
            } else {
                good = class_addMethod(cls, selector, entry.haoge_springtwelve_imp, entry.haoge_springtwelve_encoding);
            }
        }
        if (!good) { if (!existing) objc_disposeClassPair(cls); return Nil; }
        if (!existing) {
            objc_registerClassPair(cls);
            haoge_springtwelve_battery_owned_class = cls;
        }
        return cls;
    }
}

Class HaogeSpringTwelveBatteryAperturePrepareClass(Class base) {
    return haoge_springtwelve_baseABI(base)?haoge_springtwelve_subclass(base):Nil;
}

BOOL HaogeSpringTwelveBatteryApertureValidate(id element) {
    HaogeSpringTwelveBatteryApertureState *state = haoge_springtwelve_state(element);
    if (!element || !state || state.haoge_springtwelve_failed ||
        !haoge_springtwelve_baseABI(state.haoge_springtwelve_base) ||
        object_getClass(element) != haoge_springtwelve_subclass(state.haoge_springtwelve_base)) return NO;
    id client = nil, identifier = nil, unique = nil, provider = nil, upper = nil;
    if (!haoge_springtwelve_getObject(element, "clientIdentifier", &client) ||
        !haoge_springtwelve_getObject(element, "elementIdentifier", &identifier) ||
        !haoge_springtwelve_getObject(element, "uniqueElementIdentifier", &unique) ||
        !haoge_springtwelve_getObject(element, "contentProvider", &provider) ||
        !haoge_springtwelve_getObject(element, "ContentProvider", &upper)) return NO;
    if (![client isKindOfClass:[NSString class]] || ![identifier isKindOfClass:[NSString class]] ||
        ![unique isKindOfClass:[NSString class]] || ![identifier length] ||
        ![client isEqualToString:@"com.haoge.springtwelve"] || ![unique isEqual:identifier] ||
        client != state.haoge_springtwelve_identity.clientIdentifier ||
        identifier != state.haoge_springtwelve_identity.elementIdentifier ||
        provider != state.haoge_springtwelve_provider || upper != provider) return NO;
    const char *identities[] = { "clientIdentifier", "elementIdentifier", "uniqueElementIdentifier" };
    id expected[] = { client, identifier, unique };
    for (NSUInteger i = 0; i < 3; ++i) {
        id again = nil;
        if (!haoge_springtwelve_getObject(element, identities[i], &again) || again != expected[i]) return NO;
    }
    const char *modes[] = { "layoutMode", "minimumSupportedLayoutMode", "preferredLayoutMode", "maximumSupportedLayoutMode" };
    for (NSUInteger i = 0; i < 4; ++i)
        if (((long long (*)(id, SEL))objc_msgSend)(element, sel_registerName(modes[i])) != 3) return NO;
    const char *policies[] = { "hasAlertBehavior", "hasActivityBehavior", "isMinimalPresentationPossible", "isInteractiveDismissalEnabled" };
    const BOOL values[] = { YES, NO, NO, YES };
    for (NSUInteger i = 0; i < 4; ++i)
        if (((BOOL (*)(id, SEL))objc_msgSend)(element, sel_registerName(policies[i])) != values[i]) return NO;
    double duration = ((double (*)(id, SEL, double))objc_msgSend)(element, sel_registerName("preferredAlertingDuration:"), 0);
    return isfinite(duration) && duration >= 1 && duration <= 60 &&
        duration == state.haoge_springtwelve_duration && haoge_springtwelve_providerValid(provider);
}

id HaogeSpringTwelveBatteryApertureCreate(Class base, id provider, NSTimeInterval duration) {
    if (!haoge_springtwelve_baseABI(base) || !haoge_springtwelve_providerValid(provider)) {
        NSLog(@"[HaogeSpringTwelve] aperture rejected: base/provider contract"); return nil;
    }
    Class cls = haoge_springtwelve_subclass(base);
    if (!cls) { NSLog(@"[HaogeSpringTwelve] aperture rejected: runtime class"); return nil; }
    Protocol *identifying = objc_getProtocol("SAElementIdentifying");
    if (identifying) {
        @synchronized([HaogeSpringTwelveBatteryApertureIdentity class]) {
            Class identityClass = [HaogeSpringTwelveBatteryApertureIdentity class];
            if (!class_conformsToProtocol(identityClass, identifying) && !class_addProtocol(identityClass, identifying)) return nil;
        }
    }
    HaogeSpringTwelveBatteryApertureState *state = [HaogeSpringTwelveBatteryApertureState new];
    state.haoge_springtwelve_identity = [[HaogeSpringTwelveBatteryApertureIdentity alloc]
        haoge_springtwelve_initWithIdentifier:[NSString stringWithFormat:@"battery-%@", [NSUUID UUID].UUIDString]];
    state.haoge_springtwelve_provider = provider;
    state.haoge_springtwelve_layout = 3;
    state.haoge_springtwelve_duration = isfinite(duration) && duration >= 1 && duration <= 60 ? duration : 8;
    state.haoge_springtwelve_base = base;
    id<HaogeSpringTwelveBatteryApertureInitABI> allocated = [cls alloc];
    objc_setAssociatedObject(allocated, &haoge_springtwelve_battery_state_key, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // Typed init-family dispatch gives ARC the correct consumed-self/retained-result convention.
    id element = [allocated initWithIdentifier:state.haoge_springtwelve_identity contentProvider:provider];
    if (!element || element != allocated || object_getClass(element) != cls) {
        NSLog(@"[HaogeSpringTwelve] aperture rejected: initializer replaced self"); return nil;
    }
    const char *setters[] = { "setMinimumSupportedLayoutMode:", "setPreferredLayoutMode:", "setMaximumSupportedLayoutMode:" };
    for (NSUInteger i = 0; i < 3; ++i) {
        if (!haoge_springtwelve_matches(cls, setters[i], "v@:q")) return nil;
        ((void (*)(id, SEL, long long))objc_msgSend)(element, sel_registerName(setters[i]), 3);
    }
    // Match the working transient reference: initialize our state to 3, but let
    // the registered system host request actual transitions through the override.
    if (!HaogeSpringTwelveBatteryApertureValidate(element)) {
        NSLog(@"[HaogeSpringTwelve] aperture rejected: validation"); return nil;
    }
    NSLog(@"[HaogeSpringTwelve] aperture contract ready");
    return element;
}
