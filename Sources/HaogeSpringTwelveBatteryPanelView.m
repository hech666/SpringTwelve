#import "HaogeSpringTwelveBatteryPanelView.h"
#import "HaogeSpringTwelveBatteryPanelGeometry.h"

@interface HaogeSpringTwelveBatteryPanelView ()
@property(nonatomic,strong) UILabel *haoge_springtwelve_battery_titleLabel;
@property(nonatomic,strong) UILabel *haoge_springtwelve_battery_footerLabel;
@property(nonatomic,strong) UIView *haoge_springtwelve_battery_leftColumn;
@property(nonatomic,strong) UIView *haoge_springtwelve_battery_rightColumn;
@property(nonatomic,strong) NSMutableArray<UILabel *> *haoge_springtwelve_battery_leftKeys;
@property(nonatomic,strong) NSMutableArray<UILabel *> *haoge_springtwelve_battery_leftValues;
@property(nonatomic,strong) NSMutableArray<UILabel *> *haoge_springtwelve_battery_rightKeys;
@property(nonatomic,strong) NSMutableArray<UILabel *> *haoge_springtwelve_battery_rightValues;
@property(nonatomic,copy) NSArray *haoge_springtwelve_battery_leftRows;
@property(nonatomic,copy) NSArray *haoge_springtwelve_battery_rightRows;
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
    self.haoge_springtwelve_battery_leftColumn=[UIView new];
    self.haoge_springtwelve_battery_rightColumn=[UIView new];
    [self addSubview:self.haoge_springtwelve_battery_leftColumn];
    [self addSubview:self.haoge_springtwelve_battery_rightColumn];
    self.haoge_springtwelve_battery_leftKeys=[NSMutableArray array];
    self.haoge_springtwelve_battery_leftValues=[NSMutableArray array];
    self.haoge_springtwelve_battery_rightKeys=[NSMutableArray array];
    self.haoge_springtwelve_battery_rightValues=[NSMutableArray array];
    self.haoge_springtwelve_battery_footerLabel=[UILabel new];
    self.haoge_springtwelve_battery_footerLabel.font=[UIFont systemFontOfSize:8.5];
    self.haoge_springtwelve_battery_footerLabel.textColor=[UIColor colorWithWhite:0.78 alpha:1];
    self.haoge_springtwelve_battery_footerLabel.numberOfLines=2;
    self.haoge_springtwelve_battery_footerLabel.textAlignment=NSTextAlignmentCenter;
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
        if (safe.count>=12) break;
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
    self.haoge_springtwelve_battery_footer=[footer isKindOfClass:NSString.class]?footer:@"";
    self.haoge_springtwelve_battery_titleLabel.text=[title isKindOfClass:NSString.class]&&title.length?title:@"电池与设备信息";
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
- (CGFloat)haoge_springtwelve_battery_columnWidthWithKeys:(NSArray<UILabel *> *)keys values:(NSArray<UILabel *> *)values rowHeight:(CGFloat)rowHeight {
    UIFont *font=[UIFont monospacedDigitSystemFontOfSize:MIN(10,MAX(1,rowHeight-2)) weight:UIFontWeightMedium];
    for (NSUInteger i=0;i<keys.count;i++) keys[i].font=values[i].font=font;
    return [self haoge_springtwelve_battery_labelWidth:keys]+6+[self haoge_springtwelve_battery_labelWidth:values];
}
- (void)haoge_springtwelve_battery_layoutColumn:(UIView *)column keys:(NSArray<UILabel *> *)keys values:(NSArray<UILabel *> *)values x:(CGFloat)x width:(CGFloat)width y:(CGFloat)y height:(CGFloat)height rowHeight:(CGFloat)rowHeight {
    column.frame=CGRectMake(x,y,width,height);
    CGFloat keyWidth=[self haoge_springtwelve_battery_labelWidth:keys]+3;
    CGFloat valueWidth=[self haoge_springtwelve_battery_labelWidth:values];
    CGFloat gap=3,scale=MIN(1,MAX(0,width-gap)/MAX(1,keyWidth+valueWidth));
    CGFloat labelWidth=keyWidth*scale;
    for (NSUInteger i=0;i<keys.count;i++) {
        CGFloat rowY=i*rowHeight;
        keys[i].frame=CGRectMake(0,rowY,labelWidth,rowHeight);
        values[i].frame=CGRectMake(labelWidth+gap,rowY,MAX(1,width-labelWidth-gap),rowHeight);
    }
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width=CGRectGetWidth(self.bounds),height=CGRectGetHeight(self.bounds);
    NSUInteger rows=MAX(self.haoge_springtwelve_battery_leftRows.count,self.haoge_springtwelve_battery_rightRows.count);
    HaogeSpringTwelveBatteryPanelContentGeometry g=HaogeSpringTwelveBatteryPanelContentMake(width,height,(unsigned)rows,self.haoge_springtwelve_battery_footer.length>0);
    CGFloat horizontal=24,titleHeight=20,footerHeight=g.footerHeight;
    // Reserve the aperture top obstruction and rounded bottom corners.
    self.haoge_springtwelve_battery_titleLabel.frame=CGRectMake(horizontal,14,MAX(1,width*0.5-horizontal-8),titleHeight);
    CGFloat bodyY=g.bodyY,bodyHeight=g.bodyHeight;
    CGFloat rowHeight=g.rowHeight;
    CGFloat leftNatural=[self haoge_springtwelve_battery_columnWidthWithKeys:self.haoge_springtwelve_battery_leftKeys values:self.haoge_springtwelve_battery_leftValues rowHeight:rowHeight];
    CGFloat rightNatural=[self haoge_springtwelve_battery_columnWidthWithKeys:self.haoge_springtwelve_battery_rightKeys values:self.haoge_springtwelve_battery_rightValues rowHeight:rowHeight];
    HaogeSpringTwelveBatteryPanelColumns columns=HaogeSpringTwelveBatteryPanelColumnsMake(width,leftNatural,rightNatural);
    [self haoge_springtwelve_battery_layoutColumn:self.haoge_springtwelve_battery_leftColumn keys:self.haoge_springtwelve_battery_leftKeys values:self.haoge_springtwelve_battery_leftValues x:columns.leftX width:columns.leftWidth y:bodyY height:bodyHeight rowHeight:rowHeight];
    [self haoge_springtwelve_battery_layoutColumn:self.haoge_springtwelve_battery_rightColumn keys:self.haoge_springtwelve_battery_rightKeys values:self.haoge_springtwelve_battery_rightValues x:columns.rightX width:columns.rightWidth y:bodyY height:bodyHeight rowHeight:rowHeight];
    CGFloat footerInset=g.footerInset;
    self.haoge_springtwelve_battery_footerLabel.hidden=!footerHeight;
    self.haoge_springtwelve_battery_footerLabel.frame=CGRectMake(footerInset,g.footerY,MAX(1,width-2*footerInset),footerHeight);
}
@end
