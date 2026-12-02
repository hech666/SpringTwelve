from pathlib import Path
import sys
root=Path(__file__).resolve().parents[1]
p=root/'Sources/HaogeSpringTwelveBatteryOverlay.m'; s=p.read_text()
checks={
 'uses native SystemAperture base':'SBSystemApertureProvidedContentElement' in s,
 'resolves private base without a static superclass import':'NSClassFromString(@"SBSystemApertureProvidedContentElement")' in s and 'objc_allocateClassPair(base,' in s and 'objc_registerClassPair(cls)' in s and ': SBSystemApertureProvidedContentElement' not in s,
 'uses two-object system initializer':'initWithIdentifier:self contentProvider:self]' in s and 'contentProvider:self client:' not in s,
 'checks runtime subclass constructor':'instancesRespondToSelector:@selector(initWithIdentifier:contentProvider:)' in s and 'class_getSuperclass(existing)==base' in s,
 'uses main-display controller getter':'systemApertureControllerForMainDisplay' in s,
 'registers owned content element':'registerElement:' in s,
 'provides native content view':'providedView' in s,
 'implements six content provider getters':all(x in s for x in ('actionContentViewProvider','leadingContentViewProvider','minimalContentViewProvider','primaryContentViewProvider','secondaryContentViewProvider','trailingContentViewProvider')),
 'invalidates returned assertion':'invalidateWithReason:' in s and 'addInvalidationBlock:' in s,
 'system invalidation clears only the matching owned assertion':'if (expired && w.haoge_springtwelve_battery_assertion==expired)' in s and 'w.haoge_springtwelve_battery_assertion=nil;\n                        [w haoge_springtwelve_battery_finish:YES];' in s,
 'does not construct or show UIWindow':'UIWindow' not in s and 'makeKeyAndVisible' not in s,
 'does not draw a black imitation':'UIColor.blackColor' not in s and 'cornerRadius' not in s,
}
for name,ok in checks.items(): print(('PASS' if ok else 'FAIL'),name)
if not all(checks.values()): raise SystemExit(1)
print('PASS static API-contract only; no runtime/device assertion')
