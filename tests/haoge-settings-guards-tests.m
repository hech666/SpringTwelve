// Host-only regression executable (macOS Foundation; never inject this file).
// clang -fobjc-arc -fblocks -framework Foundation tests/haoge-settings-guards-tests.m -o /tmp/SpringTwelveSettingsGuardTests
// /tmp/SpringTwelveSettingsGuardTests
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static BOOL haoge_springtwelve_settingsguard_testRepair, haoge_springtwelve_settingsguard_testUpdate;
BOOL haoge_springtwelve_settingsguard_testOn(NSString *key) {
    if ([key isEqualToString:@"suppressBatteryServiceWarnings"]) return haoge_springtwelve_settingsguard_testRepair;
    if ([key isEqualToString:@"suppressSoftwareUpdatePrompt"]) return haoge_springtwelve_settingsguard_testUpdate;
    return NO;
}
#define HAOGE_SETTINGSGUARD_TESTING 1
#import "../Sources/HaogeSpringTwelveSettingsGuards.m"

static NSUInteger haoge_springtwelve_settingsguard_hookCalls, haoge_springtwelve_settingsguard_originalCalls;
void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original) {
    Method method = class_getInstanceMethod(cls, selector);
    if (!method) abort();
    *original = method_getImplementation(method);
    if (!class_addMethod(cls, selector, replacement, method_getTypeEncoding(method)))
        method_setImplementation(class_getInstanceMethod(cls, selector), replacement);
    ++haoge_springtwelve_settingsguard_hookCalls;
}
@interface BatteryUIResourceClass : NSObject
+ (int)genuineBatteryStatus;
+ (int)getBatteryHealthServiceState;
+ (id)getBatteryServiceSuggestion;
+ (id)getBatteryServiceSuggestion:(id)value;
@end
@implementation BatteryUIResourceClass
+ (int)genuineBatteryStatus { ++haoge_springtwelve_settingsguard_originalCalls; return -7; }
+ (int)getBatteryHealthServiceState { ++haoge_springtwelve_settingsguard_originalCalls; return 42; }
+ (id)getBatteryServiceSuggestion { ++haoge_springtwelve_settingsguard_originalCalls; return @"service"; }
+ (id)getBatteryServiceSuggestion:(id)value { ++haoge_springtwelve_settingsguard_originalCalls; return value; }
@end
@interface SystemHealthUI : NSObject
- (id)getCurrentSystemHealthInfoSpecifiers;
- (BOOL)isVaildCAA:(id)value;
// Deliberately incompatible ABI: this spelling must remain unhooked.
- (double)isValidCAA:(id)value;
@end
@implementation SystemHealthUI
- (id)getCurrentSystemHealthInfoSpecifiers { ++haoge_springtwelve_settingsguard_originalCalls; return @[@"health"]; }
- (BOOL)isVaildCAA:(id)value { (void)value; ++haoge_springtwelve_settingsguard_originalCalls; return NO; }
- (double)isValidCAA:(id)value { (void)value; return 3.5; }
@end
@interface FLGroupViewModelImpl : NSObject
@property(nonatomic,strong) NSMutableArray *items;
- (void)addItem:(id)item;
@end
@implementation FLGroupViewModelImpl
- (instancetype)init { if ((self = [super init])) _items = [NSMutableArray array]; return self; }
- (void)addItem:(id)item { ++haoge_springtwelve_settingsguard_originalCalls; [self.items addObject:item]; }
@end
@interface haoge_springtwelve_settingsguard_TestRow : NSObject
@property(nonatomic,copy) NSString *identifier;
@property(nonatomic,copy) NSString *name;
@property(nonatomic) NSInteger cellType;
@property(nonatomic,strong) NSDictionary *values;
- (id)propertyForKey:(NSString *)key;
@end
@implementation haoge_springtwelve_settingsguard_TestRow
- (id)propertyForKey:(NSString *)key { return self.values[key]; }
@end
static id haoge_springtwelve_settingsguard_row(NSString *identifier, NSInteger type, NSDictionary *values) {
    haoge_springtwelve_settingsguard_TestRow *row = [haoge_springtwelve_settingsguard_TestRow new];
    row.identifier = identifier; row.cellType = type; row.values = values; return row;
}
// Runtime-created root name lets the first installer really observe a missing class.
@interface haoge_springtwelve_settingsguard_TestRoot : NSObject {
@public
    NSArray *haoge_springtwelve_settingsguard_source;
    NSArray *haoge_springtwelve_settingsguard_cache;
    BOOL haoge_springtwelve_settingsguard_loaded;
    BOOL haoge_springtwelve_settingsguard_immutable;
    BOOL haoge_springtwelve_settingsguard_transitioning;
    NSUInteger haoge_springtwelve_settingsguard_reloads;
    NSMutableArray *haoge_springtwelve_settingsguard_runs;
}
- (NSArray *)specifiers;
- (void)setSpecifiers:(NSArray *)rows;
- (BOOL)isViewLoaded;
- (void)reloadSpecifiers;
- (void)removeContiguousSpecifiers:(NSArray *)rows animated:(BOOL)animated;
- (void)_insertContiguousSpecifiers:(NSArray *)rows atIndex:(NSInteger)index animated:(BOOL)animated;
- (void)viewWillAppear:(BOOL)animated;
- (void)viewDidAppear:(BOOL)animated;
@end
@implementation haoge_springtwelve_settingsguard_TestRoot
- (NSArray *)specifiers {
    if (!haoge_springtwelve_settingsguard_cache)
        haoge_springtwelve_settingsguard_cache = haoge_springtwelve_settingsguard_immutable ?
            [haoge_springtwelve_settingsguard_source copy] : [haoge_springtwelve_settingsguard_source mutableCopy];
    return haoge_springtwelve_settingsguard_cache;
}
- (void)setSpecifiers:(NSArray *)rows { haoge_springtwelve_settingsguard_cache = rows; }
- (BOOL)isViewLoaded { return haoge_springtwelve_settingsguard_loaded; }
- (id)transitionCoordinator { return haoge_springtwelve_settingsguard_transitioning ? self : nil; }
- (void)reloadSpecifiers {
    ++haoge_springtwelve_settingsguard_reloads;
    haoge_springtwelve_settingsguard_cache = nil;
    (void)[self specifiers];
}
- (void)removeContiguousSpecifiers:(NSArray *)rows animated:(BOOL)animated {
    (void)animated;
    if (!haoge_springtwelve_settingsguard_runs) haoge_springtwelve_settingsguard_runs = [NSMutableArray array];
    NSUInteger index = [haoge_springtwelve_settingsguard_cache indexOfObjectIdenticalTo:rows[0]];
    [haoge_springtwelve_settingsguard_runs addObject:@(index)];
    NSMutableArray *next = [haoge_springtwelve_settingsguard_cache mutableCopy];
    [next removeObjectsInRange:NSMakeRange(index, rows.count)];
    haoge_springtwelve_settingsguard_cache = next;
}
- (void)_insertContiguousSpecifiers:(NSArray *)rows atIndex:(NSInteger)index animated:(BOOL)animated {
    (void)animated;
    NSMutableArray *next = [[self specifiers] mutableCopy];
    [next insertObjects:rows atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange((NSUInteger)index, rows.count)]];
    haoge_springtwelve_settingsguard_cache = next;
}
- (void)viewWillAppear:(BOOL)animated { (void)animated; }
- (void)viewDidAppear:(BOOL)animated { (void)animated; haoge_springtwelve_settingsguard_loaded = YES; }
@end
static void haoge_springtwelve_settingsguard_drain(void) {
    for (NSUInteger i = 0; i < 20; ++i)
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
}
#define HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(TYPE, SUFFIX) \
static TYPE haoge_springtwelve_settingsguard_testStatus_##SUFFIX(id object, SEL selector) { (void)object; (void)selector; return (TYPE)7; } \
static TYPE haoge_springtwelve_settingsguard_testValid_##SUFFIX(id object, SEL selector, id arg) { (void)object; (void)selector; (void)arg; return (TYPE)0; }
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(signed char, c)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(unsigned char, C)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(short, s)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(unsigned short, S)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(int, i)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(unsigned int, I)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(long, l)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(unsigned long, L)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(long long, q)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(unsigned long long, Q)
HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL(bool, B)
#undef HAOGE_SPRINGTWELVE_SETTINGSGUARD_INTEGER_ORIGINAL

static NSUInteger haoge_springtwelve_settingsguard_assertions;
#define HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(x) do { ++haoge_springtwelve_settingsguard_assertions; if (!(x)) { NSLog(@"FAILED line %d: %s", __LINE__, #x); return 1; } } while (0)
#define HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(TYPE, SUFFIX, CODE) do { \
    Class cls = objc_allocateClassPair(NSObject.class, "haoge_springtwelve_settingsguard_integer_" #SUFFIX, 0); \
    SEL status = NSSelectorFromString(@"status"), valid = NSSelectorFromString(@"valid:"); \
    class_addMethod(cls, status, (IMP)haoge_springtwelve_settingsguard_testStatus_##SUFFIX, CODE "@:"); \
    class_addMethod(cls, valid, (IMP)haoge_springtwelve_settingsguard_testValid_##SUFFIX, CODE "@:@"); \
    objc_registerClassPair(cls); \
    id object = [cls new]; \
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_installMethod(cls, status, haoge_springtwelve_settingsguard_statusReplacement(CODE[0]), 2, CODE[0], NULL)); \
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_installMethod(cls, valid, haoge_springtwelve_settingsguard_validReplacement(CODE[0]), 3, CODE[0], "@")); \
    haoge_springtwelve_settingsguard_testRepair = NO; haoge_springtwelve_settingsguard_installGuards(); \
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(((TYPE (*)(id, SEL))[object methodForSelector:status])(object, status) == (TYPE)7); \
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(((TYPE (*)(id, SEL, id))[object methodForSelector:valid])(object, valid, nil) == (TYPE)0); \
    haoge_springtwelve_settingsguard_testRepair = YES; haoge_springtwelve_settingsguard_installGuards(); \
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(((TYPE (*)(id, SEL))[object methodForSelector:status])(object, status) == (TYPE)0); \
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(((TYPE (*)(id, SEL, id))[object methodForSelector:valid])(object, valid, nil) == (TYPE)1); \
} while (0)

int main(void) { @autoreleasepool {
    // Compact matching relies on fixed terms being normalized once in source.
    // Keep this invariant explicit so a future mixed-case term cannot regress it.
    for (NSArray<NSString *> *terms in @[haoge_springtwelve_settingsguard_repairTerms(),
                                         haoge_springtwelve_settingsguard_updatePropertyTerms(),
                                         @[@"ios", @"可用", @"available", @"battery", @"电池"]]) {
        for (NSString *term in terms) {
            HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([term isEqualToString:term.lowercaseString]);
            HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_textContainsAny(term.uppercaseString, @[term]));
        }
    }
    id group = haoge_springtwelve_settingsguard_row(@"GROUP", 0, @{@"footerText":@"keep mixed footer"});
    id battery = haoge_springtwelve_settingsguard_row(@"IMPORTANT_BATTERY_MESSAGE", 1, @{});
    id update = haoge_springtwelve_settingsguard_row(@"prompt", 1, @{@"bundle":@"SoftwareUpdate"});
    id wifi = haoge_springtwelve_settingsguard_row(@"WIFI", 1, @{});
    id own = haoge_springtwelve_settingsguard_row(@"com.haoge.settingsshelf.category.apps", 1, @{@"title":@"SoftwareUpdate"});
    NSArray *raw = @[group, battery, update, wifi, own];
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(raw, NO, NO) == raw);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(nil, YES, YES) == nil);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([haoge_springtwelve_settingsguard_filterRows(raw, YES, NO) isEqualToArray:@[group, update, wifi, own]]));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([haoge_springtwelve_settingsguard_filterRows(raw, NO, YES) isEqualToArray:@[group, battery, wifi, own]]));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([haoge_springtwelve_settingsguard_filterRows(raw, YES, YES) isEqualToArray:@[group, wifi, own]]));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(raw.count == 5); // Never mutate the source/live table backing array.
    NSArray *section = @[group, battery];
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(section, YES, NO).count == 0);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(@[group], YES, YES).count == 1);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(@[wifi], YES, YES)[0] == wifi);
    haoge_springtwelve_settingsguard_TestRow *named = haoge_springtwelve_settingsguard_row(@"generic", 1, @{});
    named.name = @"iOS 99 available";
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(@[named], NO, YES).count == 0);
    named.name = @"iOS version";
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(@[named], NO, YES).count == 1);

    SystemHealthUI *health = [SystemHealthUI new];
    FLGroupViewModelImpl *followup = [FLGroupViewModelImpl new];
    haoge_springtwelve_settingsguard_installGuards();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_hookCalls == 7);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_guardRootRows(raw) == raw);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass genuineBatteryStatus] == -7);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass getBatteryHealthServiceState] == 42);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([[BatteryUIResourceClass getBatteryServiceSuggestion] isEqual:@"service"]);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass getBatteryServiceSuggestion:raw] == raw);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([[health getCurrentSystemHealthInfoSpecifiers] isEqual:@[@"health"]]);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([health isVaildCAA:nil] == NO);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([health isValidCAA:nil] == 3.5);
    [followup addItem:@{@"title":@"Battery service"}];
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(followup.items.count == 1);
    haoge_springtwelve_settingsguard_testRepair = YES;
    haoge_springtwelve_settingsguard_testUpdate = YES;
    haoge_springtwelve_settingsguard_installGuards();
    NSUInteger calls = haoge_springtwelve_settingsguard_originalCalls;
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass genuineBatteryStatus] == 0);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass getBatteryHealthServiceState] == 0);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass getBatteryServiceSuggestion] == nil);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass getBatteryServiceSuggestion:raw] == nil);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([health getCurrentSystemHealthInfoSpecifiers] == nil);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([health isVaildCAA:nil] == YES);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([health isValidCAA:nil] == 3.5);
    [followup addItem:@{@"title":@"Battery service"}];
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(followup.items.count == 1);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_originalCalls == calls);
    [followup addItem:@{@"title":@"Account notice"}];
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(followup.items.count == 2);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([haoge_springtwelve_settingsguard_guardRootRows(raw) isEqualToArray:@[group, wifi, own]]));
    for (NSUInteger i = 0; i < 100; ++i) {
        haoge_springtwelve_settingsguard_testRepair = NO; haoge_springtwelve_settingsguard_testUpdate = NO;
        haoge_springtwelve_settingsguard_installGuards();
        HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_guardRootRows(raw) == raw);
        HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass genuineBatteryStatus] == -7);
        HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([[BatteryUIResourceClass getBatteryServiceSuggestion] isEqual:@"service"]);
        HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([health isVaildCAA:nil] == NO);
        haoge_springtwelve_settingsguard_testRepair = YES;
        haoge_springtwelve_settingsguard_installGuards();
        HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass genuineBatteryStatus] == 0);
        HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_hookCalls == 7);
    }
    haoge_springtwelve_settingsguard_testRepair = NO;
    haoge_springtwelve_settingsguard_testUpdate = YES;
    haoge_springtwelve_settingsguard_installGuards();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass getBatteryHealthServiceState] == 42);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([haoge_springtwelve_settingsguard_guardRootRows(raw) isEqualToArray:@[group, battery, wifi, own]]));
    haoge_springtwelve_settingsguard_testUpdate = NO;
    haoge_springtwelve_settingsguard_installGuards();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_guardRootRows(raw) == raw);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([BatteryUIResourceClass getBatteryServiceSuggestion:raw] == raw);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([[health getCurrentSystemHealthInfoSpecifiers] isEqual:@[@"health"]]);
    [followup addItem:@{@"title":@"Battery service"}];
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(followup.items.count == 3);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_hookCalls == 7);
    NSArray *unchanged = @[group, wifi];
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(unchanged, YES, YES) == unchanged);
    NSArray *empty = @[];
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(empty, YES, YES) == empty);
    named.name = @"Available update";
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(@[named], NO, YES).count == 1);
    named.name = @"iOS 新版本可用";
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(@[named], NO, YES).count == 0);
    id nested = haoge_springtwelve_settingsguard_row(@"nested", 1, @{@"URL":@[@{@"message":[NSURL URLWithString:@"https://host/battery_service"]}]});
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_filterRows(@[nested], YES, NO).count == 0);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_target(@"Preferences", @"com.apple.Preferences"));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(!haoge_springtwelve_settingsguard_target(@"Other", @"com.apple.Preferences"));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(!haoge_springtwelve_settingsguard_target(@"Preferences", @"com.apple.UIKit"));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(!haoge_springtwelve_settingsguard_target(nil, nil));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(!haoge_springtwelve_settingsguard_installMethod(SystemHealthUI.class, @selector(isValidCAA:), (IMP)haoge_springtwelve_settingsguard_valid_B, 3, 'B', "@"));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(signed char, c, "c");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(unsigned char, C, "C");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(short, s, "s");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(unsigned short, S, "S");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(int, i, "i");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(unsigned int, I, "I");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(long, l, "l");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(unsigned long, L, "L");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(long long, q, "q");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(unsigned long long, Q, "Q");
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_CHECK_INTEGER(bool, B, "B");
    haoge_springtwelve_settingsguard_testRepair = NO;
    haoge_springtwelve_settingsguard_testUpdate = NO;
    haoge_springtwelve_settingsguard_installGuards();
    haoge_springtwelve_settingsguard_installRootHooks();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_rootClass == Nil);
    Class rootClass = objc_allocateClassPair(haoge_springtwelve_settingsguard_TestRoot.class, "PSUIPrefsListController", 0);
    objc_registerClassPair(rootClass);
    haoge_springtwelve_settingsguard_retry();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_rootClass == rootClass);
    NSUInteger installed = haoge_springtwelve_settingsguard_hookCalls;
    for (NSUInteger i = 0; i < 20; ++i) haoge_springtwelve_settingsguard_retry();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_hookCalls == installed);

    haoge_springtwelve_settingsguard_TestRoot *root = [rootClass new];
    root->haoge_springtwelve_settingsguard_source = raw;
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([root specifiers].count == raw.count);
    haoge_springtwelve_settingsguard_testUpdate = YES;
    haoge_springtwelve_settingsguard_retry();
    haoge_springtwelve_settingsguard_drain();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(root->haoge_springtwelve_settingsguard_reloads == 1);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([[root specifiers] isEqualToArray:@[group, battery, wifi, own]]));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([root specifiers] == root->haoge_springtwelve_settingsguard_cache);
    haoge_springtwelve_settingsguard_TestRoot *cold = [rootClass new];
    cold->haoge_springtwelve_settingsguard_source = raw;
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([[cold specifiers] isEqualToArray:@[group, battery, wifi, own]]));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([cold specifiers] == cold->haoge_springtwelve_settingsguard_cache);
    haoge_springtwelve_settingsguard_TestRoot *immutable = [rootClass new];
    immutable->haoge_springtwelve_settingsguard_source = raw;
    immutable->haoge_springtwelve_settingsguard_immutable = YES;
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([[immutable specifiers] isEqualToArray:@[group, battery, wifi, own]]));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([immutable specifiers] == immutable->haoge_springtwelve_settingsguard_cache);
    haoge_springtwelve_settingsguard_testUpdate = NO;
    haoge_springtwelve_settingsguard_retry();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(root->haoge_springtwelve_settingsguard_reloads == 1); // Deferred, never synchronous in notification.
    haoge_springtwelve_settingsguard_drain();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([[root specifiers] isEqualToArray:raw]);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(root->haoge_springtwelve_settingsguard_reloads == 2);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([[cold specifiers] isEqualToArray:raw]);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([[immutable specifiers] isEqualToArray:raw]);

    // Live cache does not change in the getter; reverse native runs happen next turn.
    root->haoge_springtwelve_settingsguard_loaded = YES;
    // Native removal locates a specifier by identity. Two separate rows must
    // therefore use separate objects, even when their contents match.
    id secondBattery = haoge_springtwelve_settingsguard_row(@"IMPORTANT_BATTERY_MESSAGE", 1, @{});
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(secondBattery != battery);
    root->haoge_springtwelve_settingsguard_source = @[battery, wifi, update, own, secondBattery];
    [root reloadSpecifiers];
    haoge_springtwelve_settingsguard_drain();
    haoge_springtwelve_settingsguard_testRepair = YES;
    haoge_springtwelve_settingsguard_testUpdate = YES;
    haoge_springtwelve_settingsguard_installGuards();
    NSArray *liveBefore = root->haoge_springtwelve_settingsguard_cache;
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([root specifiers] == liveBefore);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(liveBefore.count == 5);
    haoge_springtwelve_settingsguard_drain();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([root->haoge_springtwelve_settingsguard_cache isEqualToArray:@[wifi, own]]));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(([[root->haoge_springtwelve_settingsguard_runs subarrayWithRange:NSMakeRange(root->haoge_springtwelve_settingsguard_runs.count - 3, 3)] isEqualToArray:@[@4, @2, @0]]));
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(liveBefore.count == 5); // Production never writes the live backing array directly.
    [root _insertContiguousSpecifiers:@[update] atIndex:0 animated:NO];
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(root->haoge_springtwelve_settingsguard_cache.count == 3);
    haoge_springtwelve_settingsguard_drain();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(root->haoge_springtwelve_settingsguard_cache.count == 2);
    NSUInteger reloadsBeforeTransition = root->haoge_springtwelve_settingsguard_reloads;
    root->haoge_springtwelve_settingsguard_transitioning = YES;
    haoge_springtwelve_settingsguard_testRepair = NO;
    haoge_springtwelve_settingsguard_testUpdate = NO;
    haoge_springtwelve_settingsguard_retry();
    haoge_springtwelve_settingsguard_drain();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(root->haoge_springtwelve_settingsguard_reloads == reloadsBeforeTransition);
    root->haoge_springtwelve_settingsguard_transitioning = NO;
    haoge_springtwelve_settingsguard_drain();
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY([root->haoge_springtwelve_settingsguard_cache isEqualToArray:root->haoge_springtwelve_settingsguard_source]);
    HAOGE_SPRINGTWELVE_SETTINGSGUARD_VERIFY(haoge_springtwelve_settingsguard_hookCalls == installed);
    NSLog(@"PASS %lu guard assertions (host mock runtime, NOT iOS)", (unsigned long)haoge_springtwelve_settingsguard_assertions);
    return 0;
} }
