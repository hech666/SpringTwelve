//
//  KayokoCore.h
//  Kayoko
//
//  Created by Alexandra Aurora Göttlicher
//

#import <UIKit/UIKit.h>

@class KayokoView;

static CGFloat const kHeight = 420;

static KayokoView* kayokoView;

static NSUserDefaults* preferences;
static BOOL pfEnabled;

static NSUInteger pfMaximumHistoryAmount;
static BOOL pfSaveText;
static BOOL pfSaveImages;
static BOOL pfAutomaticallyPaste;

@interface UIStatusBarWindow  : UIWindow
@end
