# Battery native panel layout candidate after67

## Observed failure
On2026-12-02 user reported67 installed and shared photo_A1D5BD31.jpeg: wide blank black island, no battery text/panel. CI67 and two Foundation factory tests passed; they did not execute UIKit/layout/private backend. Do not label67 functionally successful or assume all66 crash scenarios fixed.

## Changes
- Keep real SystemAperture registration and mode3. No replacement UIWindow or recording changes.
- Install9 UIKit-typed view/fitting/outsets/host/transition methods on the factory-owned subclass BEFORE system initializer. Do not hook system base. Validate inherited ABI and reject foreign overrides before installing.
- leadingView returns this element's independently owned provider.providedView. Layout callbacks mount only an unattached view, never steal it from another container, constrain it to actual superview and deactivate previous own constraints on container changes.
- The view preserves the original left battery rows and right device rows as two independent columns. Each column keeps key/value labels separate, with bounded 10pt text scaling, a shared vertical scroll region for short screens, and the existing title/footer. It no longer concatenates both columns into one long line. No battery measurement or collection logic changes here.
- Production geometry is bounded per screen. Reference calibration360x64 and(-2,-120,-33,-120) is scaled to battery-specific width/height. This is an experimental design, NOT proof of exact backend dimensions; suggested/maximum outsets are not used for mode3, as maximum semantics remain unknown. Fitting echoes system-resolved size like the reference, so actual height/width must be checked on target hardware.

## Independent review
Local read-only review found no confirmed new compile/struct ABI/ARC/initialization/blocking layout defect. It flagged an optional setContentContainer setter mounting too early as a conditional sticky-container risk. Post-review delta: REMOVE that newly introduced setter entirely; mounting now occurs only through native layout/transition callbacks. Also clarify ObjC class registration vs native element registration in comment. No other post-review substantive change.

## Validation boundary
Ten strict -Os/-Oz modern arm64e source objects, production geometry105989 checks per optimization, static contract negative regressions and unchanged feature contracts pass locally. No current linkeddeb, remote CI, real UIKit execution, installation or target SystemAperture validation. Existing Foundation tests exercise factory plus NSObject substitute, not this UIKit bridge. New geometry tests execute the production C policy, not UIView behavior. CI adds geometry and static layout gates.

Target acceptance must confirm visible text, correct host bounds/label frames, scrolling, updates, repeat presentations, timeout/dismissal, lock-screen finish and no residue/crash. A passed build alone is insufficient.
