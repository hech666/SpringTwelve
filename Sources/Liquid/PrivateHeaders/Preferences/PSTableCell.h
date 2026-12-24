#import <UIKit/UIKit.h>

@class PSSpecifier;

@interface PSTableCell : UITableViewCell
@property (nonatomic, retain) PSSpecifier *specifier;
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier specifier:(PSSpecifier *)specifier;
- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier;
@end
