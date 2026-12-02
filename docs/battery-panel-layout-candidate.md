# Battery native panel candidate after69

69 target screenshot photo_8D2E1851.jpeg confirms two visible columns, but right first-row text and footer are partly obscured. The screenshot alone does not establish the exact private mask geometry.

This revision removes the battery-brand/model and network-status rows, their dedicated parsing/collection and IPv4-status function. Real-time interface byte-rate remains. The helper also stops collecting unused scalar fields. Preferences, recording and native element lifetime contracts remain unchanged.

The panel uses ordinary UIView columns; no scroll view, bounce, content size or content offset remains. Both sides have 12 rows. Production geometry reserves top space (up to50pt), places the footer16pt inside the bottom, insets it up to32pt and allows two lines. Row height fits the remaining body height and uses up to10pt text. The title remains in the left half of the header. Repeated title state and unused layout arguments were removed.

Real SystemAperture mounting, typed ABI checks, provider ownership, registration and invalidation stay intact. No replacement window. Resolved native host bounds may differ from requested size; fixed layout cannot guarantee readable text in an arbitrarily collapsed host. The target iPhone14ProMax/iOS16.6.1 needs verification of all24 rows, footer, first row, refresh and repeated presentations.

Local strict modern arm64e compile and production C geometry tests are not UIKit/private-backend execution. Foundation CI factory tests also do not execute this panel. Do not claim target clipping resolved until a new target screenshot confirms it.
