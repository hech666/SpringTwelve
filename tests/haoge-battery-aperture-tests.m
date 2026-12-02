#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import "HaogeSpringTwelveBatteryApertureElement.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
static unsigned haoge_springtwelve_checks;
#define CHECK(x) do { ++haoge_springtwelve_checks; if (!(x)) { fprintf(stderr,"FAIL %s:%d %s\n",__FILE__,__LINE__,#x); abort(); } } while (0)
static id HaogeObject(id o,const char *s) { return ((id(*)(id,SEL))objc_msgSend)(o,sel_registerName(s)); }
static long long HaogeMode(id o,const char *s) { return ((long long(*)(id,SEL))objc_msgSend)(o,sel_registerName(s)); }
static int haoge_springtwelve_initCase;
static unsigned haoge_springtwelve_setters;
static __weak id haoge_springtwelve_observedElement;
static __weak id haoge_springtwelve_observedIdentity;

@interface HaogeSpringTwelveTestApertureBase : NSObject
@property(nonatomic,weak) id haoge_springtwelve_baseProvider;
@property(nonatomic) long long haoge_springtwelve_superMode;
@property(nonatomic) long long haoge_springtwelve_superReason;
- (instancetype)initWithIdentifier:(id)identity contentProvider:(id)provider;
- (void)setMinimumSupportedLayoutMode:(long long)mode;
- (void)setPreferredLayoutMode:(long long)mode;
- (void)setMaximumSupportedLayoutMode:(long long)mode;
- (void)setLayoutMode:(long long)mode reason:(long long)reason;
@end
@implementation HaogeSpringTwelveTestApertureBase
- (instancetype)initWithIdentifier:(id)identity contentProvider:(id)provider {
    self=[super init];
    if (self) {
        haoge_springtwelve_observedElement=self; haoge_springtwelve_observedIdentity=identity;
        CHECK([HaogeObject(self,"clientIdentifier") isEqual:HaogeObject(identity,"clientIdentifier")]);
        CHECK([HaogeObject(self,"elementIdentifier") length]>0);
        CHECK([HaogeObject(self,"uniqueElementIdentifier") isEqual:HaogeObject(identity,"elementIdentifier")]);
        CHECK(HaogeObject(self,"contentProvider")==provider);
        CHECK(HaogeObject(self,"ContentProvider")==provider);
        CHECK(HaogeMode(self,"layoutMode")==3);
        self.haoge_springtwelve_baseProvider=provider;
        if (haoge_springtwelve_initCase==1) return nil;
        if (haoge_springtwelve_initCase==2) return (id)[NSObject new];
    }
    return self;
}
- (void)setMinimumSupportedLayoutMode:(long long)mode { CHECK(mode==3); ++haoge_springtwelve_setters; }
- (void)setPreferredLayoutMode:(long long)mode { CHECK(mode==3); ++haoge_springtwelve_setters; }
- (void)setMaximumSupportedLayoutMode:(long long)mode { CHECK(mode==3); ++haoge_springtwelve_setters; }
- (void)setLayoutMode:(long long)mode reason:(long long)reason { self.haoge_springtwelve_superMode=mode; self.haoge_springtwelve_superReason=reason; }
@end

@interface HaogeSpringTwelveTestProvider : NSObject
@property(nonatomic,strong) id haoge_springtwelve_view;
@property(nonatomic) BOOL haoge_springtwelve_empty;
- (id)providedView;
- (id)leadingContentViewProvider;
- (id)minimalContentViewProvider;
- (id)primaryContentViewProvider;
- (id)actionContentViewProvider;
- (id)secondaryContentViewProvider;
- (id)trailingContentViewProvider;
@end
@implementation HaogeSpringTwelveTestProvider
- (instancetype)init { self=[super init]; if(self) _haoge_springtwelve_view=[NSObject new]; return self; }
- (id)providedView { return self.haoge_springtwelve_view; }
- (id)leadingContentViewProvider { return self.haoge_springtwelve_empty ? nil:self; }
- (id)minimalContentViewProvider { return self; }
- (id)primaryContentViewProvider { return self; }
- (id)actionContentViewProvider { return nil; }
- (id)secondaryContentViewProvider { return nil; }
- (id)trailingContentViewProvider { return nil; }
@end
@interface HaogeSpringTwelveTestWrongProvider : NSObject
- (long long)leadingContentViewProvider;
@end
@implementation HaogeSpringTwelveTestWrongProvider
- (long long)leadingContentViewProvider { return 0; }
@end
static void HaogeWrongMode(id self,SEL cmd,double mode,long long reason) { (void)self;(void)cmd;(void)mode;(void)reason; }
static id HaogeEmptyIdentity(id self,SEL cmd) { (void)self;(void)cmd; return nil; }

int main(void) { @autoreleasepool {
    Class base=[HaogeSpringTwelveTestApertureBase class];
    HaogeSpringTwelveTestProvider *provider=[HaogeSpringTwelveTestProvider new];
    CHECK(!HaogeSpringTwelveBatteryApertureValidate(nil));
    CHECK(!HaogeSpringTwelveBatteryApertureCreate(Nil,provider,8));
    CHECK(!HaogeSpringTwelveBatteryApertureCreate([NSObject class],provider,8));
    CHECK(!HaogeSpringTwelveBatteryApertureCreate(base,nil,8));
    CHECK(!HaogeSpringTwelveBatteryApertureCreate(base,[NSObject new],8));
    CHECK(!HaogeSpringTwelveBatteryApertureCreate(base,[HaogeSpringTwelveTestWrongProvider new],8));
    provider.haoge_springtwelve_empty=YES;
    CHECK(!HaogeSpringTwelveBatteryApertureCreate(base,provider,8));
    provider.haoge_springtwelve_empty=NO; provider.haoge_springtwelve_view=nil;
    CHECK(!HaogeSpringTwelveBatteryApertureCreate(base,provider,8));
    provider.haoge_springtwelve_view=[NSObject new];
    Class bad=objc_allocateClassPair(base,"HaogeSpringTwelveTestBadABIBase",0);
    CHECK(bad!=Nil); CHECK(class_addMethod(bad,sel_registerName("setLayoutMode:reason:"),(IMP)HaogeWrongMode,"v@:dq"));
    objc_registerClassPair(bad);
    CHECK(!HaogeSpringTwelveBatteryApertureCreate(bad,provider,8));
    id element=HaogeSpringTwelveBatteryApertureCreate(base,provider,8);
    CHECK(element!=nil); CHECK(HaogeSpringTwelveBatteryApertureValidate(element));
    CHECK(haoge_springtwelve_setters==3);
    // No speculative superclass transition before registration. The loop below
    // separately proves that real host requests reach super with normalized mode.
    CHECK([(HaogeSpringTwelveTestApertureBase *)element haoge_springtwelve_superMode]==0);
    CHECK(![haoge_springtwelve_observedIdentity respondsToSelector:sel_registerName("setElementIdentifier:")]);
    CHECK([haoge_springtwelve_observedIdentity copy]==haoge_springtwelve_observedIdentity);
    NSString *first=HaogeObject(element,"elementIdentifier");
    for (unsigned i=0;i<32;++i) {
        id other=HaogeSpringTwelveBatteryApertureCreate(base,provider,8);
        CHECK(other!=nil); CHECK(HaogeSpringTwelveBatteryApertureValidate(other));
        CHECK(![first isEqual:HaogeObject(other,"elementIdentifier")]);
        CHECK([first isEqual:HaogeObject(element,"elementIdentifier")]);
    }
    for (long long mode=-1;mode<=5;++mode) {
        ((void(*)(id,SEL,long long,long long))objc_msgSend)(element,sel_registerName("setLayoutMode:reason:"),mode,47);
        CHECK(HaogeMode(element,"layoutMode")==3);
        CHECK([(HaogeSpringTwelveTestApertureBase *)element haoge_springtwelve_superMode]==3);
        CHECK([(HaogeSpringTwelveTestApertureBase *)element haoge_springtwelve_superReason]==47);
    }
    const double durations[]={NAN,INFINITY,-1,0,0.5,1,8,60,61};
    for (unsigned i=0;i<sizeof(durations)/sizeof(durations[0]);++i) {
        id e=HaogeSpringTwelveBatteryApertureCreate(base,provider,durations[i]); CHECK(e!=nil);
        double expected=isfinite(durations[i])&&durations[i]>=1&&durations[i]<=60 ? durations[i]:8;
        CHECK(((double(*)(id,SEL,double))objc_msgSend)(e,sel_registerName("preferredAlertingDuration:"),2)==expected);
    }
    Method unique=class_getInstanceMethod(object_getClass(element),sel_registerName("uniqueElementIdentifier"));
    IMP original=method_setImplementation(unique,(IMP)HaogeEmptyIdentity);
    CHECK(!HaogeSpringTwelveBatteryApertureValidate(element));
    CHECK(!HaogeSpringTwelveBatteryApertureCreate(base,provider,8));
    method_setImplementation(unique,original);
    CHECK(HaogeSpringTwelveBatteryApertureValidate(element));
    provider.haoge_springtwelve_empty=YES; CHECK(!HaogeSpringTwelveBatteryApertureValidate(element));
    provider.haoge_springtwelve_empty=NO;
    for (int scenario=1;scenario<=2;++scenario) {
        haoge_springtwelve_initCase=scenario;
        CHECK(!HaogeSpringTwelveBatteryApertureCreate(base,provider,8));
        haoge_springtwelve_initCase=0;
    }
    __weak id weakProvider=nil,weakView=nil,weakElement=nil;
    @autoreleasepool {
        HaogeSpringTwelveTestProvider *p=[HaogeSpringTwelveTestProvider new];
        weakProvider=p; weakView=p.haoge_springtwelve_view;
        id e=HaogeSpringTwelveBatteryApertureCreate(base,p,8); weakElement=e; CHECK(e!=nil);
        p=nil; CHECK(weakProvider!=nil); CHECK(weakView!=nil);
        CHECK(HaogeSpringTwelveBatteryApertureValidate(e)); e=nil;
    }
    CHECK(weakElement==nil); CHECK(weakProvider==nil); CHECK(weakView==nil);
    for (int scenario=1;scenario<=2;++scenario) {
        @autoreleasepool {
            HaogeSpringTwelveTestProvider *p=[HaogeSpringTwelveTestProvider new]; weakProvider=p;
            haoge_springtwelve_initCase=scenario;
            CHECK(!HaogeSpringTwelveBatteryApertureCreate(base,p,8));
            haoge_springtwelve_initCase=0; p=nil;
        }
        CHECK(weakProvider==nil); CHECK(haoge_springtwelve_observedElement==nil);
    }
    printf("PASS %u same-source native battery aperture Foundation assertions; fake backend, not device validation\n",haoge_springtwelve_checks);
} return 0; }
