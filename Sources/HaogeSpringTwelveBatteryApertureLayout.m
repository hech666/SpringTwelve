#import "HaogeSpringTwelveBatteryApertureLayout.h"
#import "HaogeSpringTwelveBatteryApertureElement.h"
#import <objc/runtime.h>
#import <objc/message.h>
#include <stdlib.h>
#include <string.h>

static id<HaogeSpringTwelveBatteryApertureLayoutProviding> haoge_springtwelve_layoutProvider(id element) {
    return ((id(*)(id,SEL))objc_msgSend)(element,sel_registerName("contentProvider"));
}
// Implementations are copied to our dynamic subclass, never the system base.
@interface HaogeSpringTwelveBatteryApertureLayoutBridge : NSObject
@end
@implementation HaogeSpringTwelveBatteryApertureLayoutBridge
- (id)leadingView { return [haoge_springtwelve_layoutProvider(self) providedView]; }
- (id)minimalView { return nil; }
- (id)detachedMinimalView { return nil; }
- (id)trailingView { return nil; }
- (CGSize)sizeThatFitsSize:(CGSize)size forProvidedView:(id)view inLayoutMode:(long long)mode {
    (void)view; (void)mode;
    // Like the successful reference, fit the host's resolved expanded size.
    return size;
}
- (NSDirectionalEdgeInsets)preferredEdgeOutsetsForLayoutMode:(long long)mode suggestedOutsets:(NSDirectionalEdgeInsets)suggested maximumOutsets:(NSDirectionalEdgeInsets)maximum {
    (void)suggested; (void)maximum;
    if (mode!=3) return suggested;
    return [haoge_springtwelve_layoutProvider(self) haoge_springtwelve_battery_expandedOutsets];
}
- (void)layoutHostContainerViewWillLayoutSubviews:(id)host {
    [haoge_springtwelve_layoutProvider(self) haoge_springtwelve_battery_layoutInHost:host];
}
- (void)layoutHostContainerViewDidLayoutSubviews:(id)host {
    [haoge_springtwelve_layoutProvider(self) haoge_springtwelve_battery_layoutInHost:host];
}
- (void)contentProviderWillTransitionToSize:(CGSize)size inContainerView:(id)host transitionCoordinator:(id)coordinator {
    (void)size; (void)coordinator;
    [haoge_springtwelve_layoutProvider(self) haoge_springtwelve_battery_layoutInHost:host];
}
@end

static BOOL haoge_springtwelve_layoutSignature(Method actual, Method expected) {
    if (!actual || !expected || method_getNumberOfArguments(actual)!=method_getNumberOfArguments(expected)) return NO;
    unsigned count=method_getNumberOfArguments(actual);
    for (unsigned i=0;i<=count;++i) {
        char *a=i?method_copyArgumentType(actual,i-1):method_copyReturnType(actual);
        char *b=i?method_copyArgumentType(expected,i-1):method_copyReturnType(expected);
        const char *aa=a,*bb=b;
        while (*aa && strchr("rnNoORV",*aa)) ++aa;
        while (*bb && strchr("rnNoORV",*bb)) ++bb;
        BOOL good=strcmp(aa,bb)==0;
        if (*aa=='@' && *bb=='@' && aa[1]!='?' && bb[1]!='?') good=YES;
        free(a); free(b);
        if (!good) return NO;
    }
    return YES;
}
BOOL HaogeSpringTwelveBatteryApertureInstallLayout(Class base, id provider) {
    if (!NSThread.isMainThread) return NO;
    if (![provider conformsToProtocol:@protocol(HaogeSpringTwelveBatteryApertureLayoutProviding)] ||
        ![[provider providedView] isKindOfClass:UIView.class]) return NO;
    Class cls=HaogeSpringTwelveBatteryAperturePrepareClass(base), bridge=HaogeSpringTwelveBatteryApertureLayoutBridge.class;
    if (!cls) return NO;
    const char *names[]={"leadingView","minimalView","detachedMinimalView","trailingView",
        "sizeThatFitsSize:forProvidedView:inLayoutMode:",
        "preferredEdgeOutsetsForLayoutMode:suggestedOutsets:maximumOutsets:",
        "layoutHostContainerViewWillLayoutSubviews:","layoutHostContainerViewDidLayoutSubviews:",
        "contentProviderWillTransitionToSize:inContainerView:transitionCoordinator:"};
    // Validate the full batch before installing any method. Refuse foreign overrides.
    for (unsigned i=0;i<sizeof(names)/sizeof(names[0]);++i) {
        SEL sel=sel_registerName(names[i]);
        Method own=class_getInstanceMethod(bridge,sel), existing=class_getInstanceMethod(cls,sel);
        if (!own || (existing && !haoge_springtwelve_layoutSignature(existing,own))) return NO;
        unsigned count=0; Method *list=class_copyMethodList(cls,&count); BOOL foreign=NO;
        for (unsigned j=0;j<count;++j) if (sel_isEqual(method_getName(list[j]),sel) && method_getImplementation(list[j])!=method_getImplementation(own)) foreign=YES;
        free(list); if (foreign) return NO;
    }
    for (unsigned i=0;i<sizeof(names)/sizeof(names[0]);++i) {
        SEL sel=sel_registerName(names[i]); Method method=class_getInstanceMethod(bridge,sel);
        if (!class_addMethod(cls,sel,method_getImplementation(method),method_getTypeEncoding(method)) &&
            method_getImplementation(class_getInstanceMethod(cls,sel))!=method_getImplementation(method)) return NO;
    }
    return YES;
}
