#!/usr/bin/env python3
"""Static regression gate, deliberately not described as runtime or device proof."""
from pathlib import Path
root=Path(__file__).resolve().parents[1]
o=(root/'Sources/HaogeSpringTwelveBatteryOverlay.m').read_text()
p=(root/'Sources/HaogeSpringTwelveBatteryPanelView.m').read_text()
l=(root/'Sources/HaogeSpringTwelveBatteryApertureLayout.m').read_text()
g=(root/'Sources/HaogeSpringTwelveBatteryPanelGeometry.h').read_text()
e=(root/'Sources/HaogeSpringTwelveBatteryApertureElement.m').read_text()
checks={
 'direct native view getter':'- (id)leadingView' in l and 'providedView]' in l,
 'real CGSize fitting ABI':'- (CGSize)sizeThatFitsSize:(CGSize)size' in l,
 'real CGSize transition ABI':'- (void)contentProviderWillTransitionToSize:(CGSize)size' in l,
 'four-double outsets ABI':'- (NSDirectionalEdgeInsets)preferredEdgeOutsetsForLayoutMode:' in l,
 'host callbacks installed':all(l.count(s)>=2 for s in ('layoutHostContainerViewWillLayoutSubviews:','layoutHostContainerViewDidLayoutSubviews:','contentProviderWillTransitionToSize:')),
 'safe mount not reparent':'if (!view.superview) [(UIView *)host addSubview:view]' in o and 'isDescendantOfView:view' in o,
 'four actual container anchors':all('constraintEqualToAnchor:container.'+s+'Anchor' in o for s in ('top','leading','trailing','bottom')),
 'old constraints removed':'deactivateConstraints:self.haoge_springtwelve_battery_constraints' in o,
 'layout before system init':o.index('HaogeSpringTwelveBatteryApertureInstallLayout(base,provider)')<o.index('HaogeSpringTwelveBatteryApertureCreate(base,provider,seconds)'),
 'owned class prep no element init':'HaogeSpringTwelveBatteryAperturePrepareClass' in e and 'HaogeSpringTwelveBatteryAperturePrepareClass(base)' in l,
 'centered two-column content group':'HaogeSpringTwelveBatteryPanelColumnsMake(width,leftNatural,rightNatural)' in p and 'columns.leftX' in p and 'columns.rightX' in p,
 'measured column widths':'haoge_springtwelve_battery_columnWidthWithKeys' in p and 'sizeThatFits:CGSizeMake(CGFLOAT_MAX,18)' in p,
 'separate original left-right columns':all(s in p for s in ('haoge_springtwelve_battery_leftColumn','haoge_springtwelve_battery_rightColumn','haoge_springtwelve_battery_leftRows','haoge_springtwelve_battery_rightRows')),
 'key and value labels kept separate':'keys[i].text=' in p and 'values[i].text=' in p and 'componentsJoinedByString:@"\\n"' not in o,
 'bounded fixed rows without scrolling': 'safe.count>=12' in p and 'UIScrollView' not in p and 'contentOffset' not in p and 'HaogeSpringTwelveBatteryPanelContentMake(width,height' in p,
 'top obstruction and bottom corner padding': 'bodyY=fmin(50' in g and 'fmin(32,fmax(0,width*0.12))' in g and 'g.footerY' in p,
 'bounded production geometry':'screenWidth-24' in g and 'screenHeight*0.38' in g,
 'no replacement UIWindow':'UIWindow' not in o+l,
 'ABI checked before method installation':l.index('haoge_springtwelve_layoutSignature(existing,own)')<l.index('class_addMethod(cls,sel'),
}
for name,good in checks.items():
 print(('PASS ' if good else 'FAIL ')+name)
assert all(checks.values())
print('PASS static battery panel layout contracts only; not UIKit or private-backend execution')
