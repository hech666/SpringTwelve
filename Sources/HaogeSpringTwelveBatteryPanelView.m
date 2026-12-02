#import "HaogeSpringTwelveBatteryPanelView.h"
#import "HaogeSpringTwelveBatteryPanelGeometry.h"

@interface HaogeSpringTwelveBatteryPanelView ()
@property(nonatomic,strong) UILabel *haoge_springtwelve_battery_titleLabel;
@property(nonatomic,strong) UILabel *haoge_springtwelve_battery_footerLabel;
@property(nonatomic,strong) UIScrollView *haoge_springtwelve_battery_bodyScroll;
@property(nonatomic,strong) UIView *haoge_springtwelve_battery_leftColumn;
@property(nonatomic,strong) UIView *haoge_springtwelve_battery_rightColumn;
@property(nonatomic,strong) NSMutableArray<UILabel *> *haoge_springtwelve_battery_leftKeys;
@property(nonatomic,strong) NSMutableArray<UILabel *> *haoge_springtwelve_battery_leftValues;
@property(nonatomic,strong) NSMutableArray<UILabel *> *haoge_springtwelve_battery_rightKeys;
@property(nonatomic,strong) NSMutableArray<UILabel *> *haoge_springtwelve_battery_rightValues;
@property(nonatomic,copy) NSArray *haoge_springtwelve_battery_leftRows;
@property(nonatomic,copy) NSArray *haoge_springtwelve_battery_rightRows;
@property(nonatomic,copy) NSString *haoge_springtwelve_battery_title;
@property(nonatomic,copy) NSString *haoge_springtwelve_battery_footer;
@end

@implementation HaogeSpringTwelveBatteryPanelView
- (instancetype)initWithFrame:(CGRect)frame {
    self=[super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor=UIColor.clearColor;
    self.clipsToBounds=YES;
    self.haoge_springtwelve_battery_titleLabel=[UILabel new];
    self.haoge_springtwelve_battery_titleLabel.font=[UIFont boldSystemFontOfSize:13];
    self.haoge_springtwelve_battery_titleLabel.textColor=UIColor.whiteColor;
    self.haoge_springtwelve_battery_titleLabel.numberOfLines=1;
    self.haoge_springtwelve_battery_titleLabel.adjustsFontSizeToFitWidth=YES;
    self.haoge_springtwelve_battery_titleLabel.minimumScaleFactor=0.75;
    [self addSubview:self.haoge_springtwelve_battery_titleLabel];
    self.haoge_springtwelve_battery_bodyScroll=[UIScrollView new];
    self.haoge_springtwelve_battery_bodyScroll.backgroundColor=UIColor.clearColor;
    self.haoge_springtwelve_battery_bodyScroll.showsVerticalScrollIndicator=NO;
    self.haoge_springtwelve_battery_bodyScroll.showsHorizontalScrollIndicator=NO;
    self.haoge_springtwelve_battery_bodyScroll.alwaysBounceVertical=NO;
    self.haoge_springtwelve_battery_bodyScroll.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    [self addSubview:self.haoge_springtwelve_battery_bodyScroll];
    self.haoge_springtwelve_battery_leftColumn=[UIView new];
    self.haoge_springtwelve_battery_rightColumn=[UIView new];
    [self.haoge_springtwelve_battery_bodyScroll addSubview:self.haoge_springtwelve_battery_leftColumn];
    [self.haoge_springtwelve_battery_bodyScroll addSubview:self.haoge_springtwelve_battery_rightColumn];
    self.haoge_springtwelve_battery_leftKeys=[NSMutableArray array];
    self.haoge_springtwelve_battery_leftValues=[NSMutableArray array];
    self.haoge_springtwelve_battery_rightKeys=[NSMutableArray array];
    self.haoge_springtwelve_battery_rightValues=[NSMutableArray array];
    self.haoge_springtwelve_battery_footerLabel=[UILabel new];
    self.haoge_springtwelve_battery_footerLabel.font=[UIFont systemFontOfSize:8.5];
    self.haoge_springtwelve_battery_footerLabel.textColor=[UIColor colorWithWhite:0.78 alpha:1];
    self.haoge_springtwelve_battery_footerLabel.numberOfLines=1;
    self.haoge_springtwelve_battery_footerLabel.adjustsFontSizeToFitWidth=YES;
    self.haoge_springtwelve_battery_footerLabel.minimumScaleFactor=0.7;
    [self addSubview:self.haoge_springtwelve_battery_footerLabel];
    return self;
}
- (CGSize)intrinsicContentSize {
    CGSize screen=UIScreen.mainScreen.bounds.size;
    HaogeSpringTwelveBatteryPanelGeometry g=HaogeSpringTwelveBatteryPanelGeometryMake(screen.width,screen.height);
    return CGSizeMake(g.width,g.height);
}
- (NSString *)haoge_springtwelve_battery_display:(id)value {
    if ([value isKindOfClass:NSString.class]) return [value length]?value:@"—";
    if ([value isKindOfClass:NSNumber.class]) return [value stringValue];
    return @"—";
}
- (NSArray *)haoge_springtwelve_battery_rows:(NSArray *)rows {
    if (![rows isKindOfClass:NSArray.class]) return @[];
    NSMutableArray *safe=[NSMutableArray array];
    for (id row in rows) {
        if (safe.count>=13) break;
        if (![row isKindOfClass:NSArray.class]) { [safe addObject:@[@"",@"—"]]; continue; }
        NSString *key=[row count]?[self haoge_springtwelve_battery_display:row[0]]:@"";
        NSString *value=[row count]>1?[self haoge_springtwelve_battery_display:row[1]]:@"—";
        [safe addObject:@[key,value]];
    }
    return safe;
}
- (UILabel *)haoge_springtwelve_battery_newRowLabel:(BOOL)isKey {
    UILabel *label=[UILabel new];
    label.font=[UIFont monospacedDigitSystemFontOfSize:10 weight:UIFontWeightMedium];
    label.textColor=isKey?[UIColor colorWithWhite:0.82 alpha:1]:UIColor.whiteColor;
    label.numberOfLines=1;
    label.adjustsFontSizeToFitWidth=YES;
    label.minimumScaleFactor=0.65;
    label.lineBreakMode=NSLineBreakByClipping;
    return label;
}
- (void)haoge_springtwelve_battery_ensureRows:(NSUInteger)count
    keys:(NSMutableArray<UILabel *> *)keys values:(NSMutableArray<UILabel *> *)values container:(UIView *)container {
    while (keys.count<count) {
        UILabel *key=[self haoge_springtwelve_battery_newRowLabel:YES];
        UILabel *value=[self haoge_springtwelve_battery_newRowLabel:NO];
        [container addSubview:key]; [container addSubview:value];
        [keys addObject:key]; [values addObject:value];
    }
    for (NSUInteger i=0;i<keys.count;i++) { keys[i].hidden=i>=count; values[i].hidden=i>=count; }
}
- (void)haoge_springtwelve_battery_applyRows:(NSArray *)rows keys:(NSMutableArray<UILabel *> *)keys values:(NSMutableArray<UILabel *> *)values container:(UIView *)container {
    [self haoge_springtwelve_battery_ensureRows:rows.count keys:keys values:values container:container];
    for (NSUInteger i=0;i<rows.count;i++) {
        keys[i].text=[rows[i][0] length]?[rows[i][0] stringByAppendingString:@":"]:@"";
        values[i].text=rows[i][1];
        keys[i].accessibilityLabel=keys[i].text;
        values[i].accessibilityLabel=values[i].text;
    }
}
- (void)haoge_springtwelve_battery_updateLeftRows:(NSArray *)left rightRows:(NSArray *)right title:(NSString *)title footer:(NSString *)footer {
    self.haoge_springtwelve_battery_leftRows=[self haoge_springtwelve_battery_rows:left];
    self.haoge_springtwelve_battery_rightRows=[self haoge_springtwelve_battery_rows:right];
    self.haoge_springtwelve_battery_title=[title isKindOfClass:NSString.class]&&title.length?title:@"电池与设备信息";
    self.haoge_springtwelve_battery_footer=[footer isKindOfClass:NSString.class]?footer:@"";
    self.haoge_springtwelve_battery_titleLabel.text=self.haoge_springtwelve_battery_title;
    self.haoge_springtwelve_battery_footerLabel.text=self.haoge_springtwelve_battery_footer;
    [self haoge_springtwelve_battery_applyRows:self.haoge_springtwelve_battery_leftRows keys:self.haoge_springtwelve_battery_leftKeys values:self.haoge_springtwelve_battery_leftValues container:self.haoge_springtwelve_battery_leftColumn];
    [self haoge_springtwelve_battery_applyRows:self.haoge_springtwelve_battery_rightRows keys:self.haoge_springtwelve_battery_rightKeys values:self.haoge_springtwelve_battery_rightValues container:self.haoge_springtwelve_battery_rightColumn];
    [self setNeedsLayout];
}
- (CGFloat)haoge_springtwelve_battery_labelWidth:(NSArray<UILabel *> *)labels {
    CGFloat width=0;
    for (UILabel *label in labels) if (!label.hidden) width=MAX(width,ceil([label sizeThatFits:CGSizeMake(CGFLOAT_MAX,18)].width));
    return width;
}
- (void)haoge_springtwelve_battery_layoutColumn:(UIView *)column keys:(NSArray<UILabel *> *)keys values:(NSArray<UILabel *> *)values x:(CGFloat)x width:(CGFloat)width rows:(NSUInteger)count contentHeight:(CGFloat)contentHeight {
    column.frame=CGRectMake(x,0,width,contentHeight);
    CGFloat labelWidth=MIN(width*0.56,[self haoge_springtwelve_battery_labelWidth:keys]+3);
    CGFloat gap=3, rowHeight=16.5;
    for (NSUInteger i=0;i<keys.count;i++) {
        CGFloat y=i*rowHeight;
        keys[i].frame=CGRectMake(0,y,labelWidth,rowHeight);
        values[i].frame=CGRectMake(labelWidth+gap,y,MAX(1,width-labelWidth-gap),rowHeight);
    }
    (void)count;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width=CGRectGetWidth(self.bounds),height=CGRectGetHeight(self.bounds);
    CGFloat horizontal=12,titleHeight=20,footerHeight=self.haoge_springtwelve_battery_footer.length?14:0;
    self.haoge_springtwelve_battery_titleLabel.frame=CGRectMake(horizontal,5,MAX(1,width-2*horizontal),titleHeight);
    CGFloat bodyY=titleHeight+9,bodyHeight=MAX(1,height-bodyY-footerHeight-8);
    self.haoge_springtwelve_battery_bodyScroll.frame=CGRectMake(horizontal,bodyY,MAX(1,width-2*horizontal),bodyHeight);
    CGFloat gap=9,columnWidth=MAX(1,(CGRectGetWidth(self.haoge_springtwelve_battery_bodyScroll.bounds)-gap)/2);
    NSUInteger rows=MAX(self.haoge_springtwelve_battery_leftRows.count,self.haoge_springtwelve_battery_rightRows.count);
    CGFloat rowHeight=16.5,contentHeight=MAX(bodyHeight,rows*rowHeight);
    self.haoge_springtwelve_battery_bodyScroll.contentSize=CGSizeMake(CGRectGetWidth(self.haoge_springtwelve_battery_bodyScroll.bounds),contentHeight);
    [self haoge_springtwelve_battery_layoutColumn:self.haoge_springtwelve_battery_leftColumn keys:self.haoge_springtwelve_battery_leftKeys values:self.haoge_springtwelve_battery_leftValues x:0 width:columnWidth rows:self.haoge_springtwelve_battery_leftRows.count contentHeight:contentHeight];
    [self haoge_springtwelve_battery_layoutColumn:self.haoge_springtwelve_battery_rightColumn keys:self.haoge_springtwelve_battery_rightKeys values:self.haoge_springtwelve_battery_rightValues x:columnWidth+gap width:columnWidth rows:self.haoge_springtwelve_battery_rightRows.count contentHeight:contentHeight];
    if (footerHeight) self.haoge_springtwelve_battery_footerLabel.frame=CGRectMake(horizontal,height-footerHeight-3,MAX(1,width-2*horizontal),footerHeight);
}
@end
