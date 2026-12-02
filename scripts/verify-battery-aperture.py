from pathlib import Path
root=Path(__file__).resolve().parents[1]
s=(root/'Sources/HaogeSpringTwelveBatteryOverlay.m').read_text()
e=(root/'Sources/HaogeSpringTwelveBatteryApertureElement.m').read_text()
t=(root/'tests/haoge-battery-aperture-tests.m').read_text()
w=(root/'.github/workflows/build.yml').read_text()
checks={
 'uses native SystemAperture base':'NSClassFromString(@"SBSystemApertureProvidedContentElement")' in s,
 'resolves private base without a static superclass import':'objc_allocateClassPair(' in e and 'objc_registerClassPair(' in e and ': SBSystemApertureProvidedContentElement' not in s+e,
 'uses two-object system initializer':'initWithIdentifier:contentProvider:' in e and 'initWithIdentifier:self contentProvider:self]' not in s+e,
 'validates complete owned element before registration':'HaogeSpringTwelveBatteryApertureCreate(base,provider,seconds)' in s and 'HaogeSpringTwelveBatteryApertureValidate(e)' in s and 'HaogeSpringTwelveBatteryApertureValidate' in e,
 'three stable identity getters and fresh per-element UUID':all(x in e for x in ('clientIdentifier','elementIdentifier','uniqueElementIdentifier','NSUUID')),
 'explicit current and supported layout with superclass state update':all(x in e for x in ('layoutMode','minimumSupportedLayoutMode','preferredLayoutMode','maximumSupportedLayoutMode','setLayoutMode:reason:','objc_msgSendSuper')),
 'explicit transient alert classification':all(x in e for x in ('hasAlertBehavior','hasActivityBehavior','isMinimalPresentationPossible')),
 'critical method ABI is inspected':any(x in e for x in ('method_copyArgumentType','method_getArgumentType','NSMethodSignature')),
 'uses main-display controller getter':'systemApertureControllerForMainDisplay' in s,
 'registers owned content element':'registerElement:' in s,
 'provides independently owned native content view':'HaogeSpringTwelveBatteryApertureProvider' in s and 'provider.haoge_springtwelve_battery_view=' in s and 'providedView' in s,
 'implements six content provider getters':all(x in s for x in ('actionContentViewProvider','leadingContentViewProvider','minimalContentViewProvider','primaryContentViewProvider','secondaryContentViewProvider','trailingContentViewProvider')),
 'invalidates returned assertion':'invalidateWithReason:' in s and 'addInvalidationBlock:' in s,
 'system invalidation clears only the matching owned assertion':'if (expired && w.haoge_springtwelve_battery_assertion==expired)' in s and 'w.haoge_springtwelve_battery_assertion=nil;\n                        [w haoge_springtwelve_battery_finish:YES];' in s,
 'holds old content during invalidation':'objc_precise_lifetime' in s and 'oldElement' in s,
 'same-source Foundation runtime test is a CI gate':'HaogeSpringTwelveBatteryApertureCreate' in t and 'Sources/HaogeSpringTwelveBatteryApertureElement.m tests/haoge-battery-aperture-tests.m' in w and '"$RUNNER_TEMP/haoge-battery-aperture-tests"' in w,
 'does not construct or show UIWindow':'UIWindow' not in s+e and 'makeKeyAndVisible' not in s+e,
 'does not draw a black imitation':'UIColor.blackColor' not in s and 'cornerRadius' not in s,
}
for name,ok in checks.items(): print(('PASS' if ok else 'FAIL'),name)
if not all(checks.values()): raise SystemExit(1)
print('PASS static API-contract only; no runtime/device assertion')
