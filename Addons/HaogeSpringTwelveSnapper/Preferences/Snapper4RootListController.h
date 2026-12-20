#import "Preferences.h"

@class Snapper4DeepLinkPickerController;

@interface Snapper4RootListController : PSListController

- (void)refreshLongShotVisibility;
- (void)showURLDeepLinks;
- (id)readValueForKey:(NSString *)key fallback:(id)fallback;

@end
