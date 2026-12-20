//
//  KayokoRootListController.h
//  Kayoko
//
//  Created by Alexandra Aurora Göttlicher
//

#import "../../../HaogeSpringTwelvePrefs/HaogeSpringTwelveRootListController.h"

@interface NSConcreteNotification : NSNotification
@end

@interface PSListController (Private)
- (void)_returnKeyPressed:(NSConcreteNotification *)notification;
@end

@interface KayokoRootListController : HaogeSpringTwelveRootListController
@end

