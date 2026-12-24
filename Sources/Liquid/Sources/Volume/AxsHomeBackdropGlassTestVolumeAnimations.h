#pragma once
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
NS_ASSUME_NONNULL_BEGIN
@class AxsHomeBackdropGlassTestVolumeView;
@interface AxsHomeBackdropGlassTestVolumeMotionPlan : NSObject
@property(nonatomic) CGSize fromSize;
@property(nonatomic) CGSize toSize;
@property(nonatomic) double fromRadius;
@property(nonatomic) double toRadius;
@property(nonatomic) BOOL hasSizeTransition;
@property(nonatomic, strong, nullable) CAAnimation *sizeAnimation;
@property(nonatomic, weak, nullable) CALayer *sourceLayer;
@end
FOUNDATION_EXPORT AxsHomeBackdropGlassTestVolumeMotionPlan *AxsHomeBackdropGlassTestVolumeBuildMotionPlan(UIView *material, UIView * _Nullable wrapper, UIView *hudRoot);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestVolumeApplyMotionPlan(AxsHomeBackdropGlassTestVolumeMotionPlan *plan, UIView *material, UIView * _Nullable wrapper, UIView *hudRoot, AxsHomeBackdropGlassTestVolumeView *glass);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestVolumeRestoreMotionTree(UIView *root);
NS_ASSUME_NONNULL_END
