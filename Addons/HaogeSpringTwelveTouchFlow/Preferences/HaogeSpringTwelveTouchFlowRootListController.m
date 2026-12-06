#import "HaogeSpringTwelveTouchFlowRootListController.h"
#import "HaogeSpringTwelveTouchFlowStorage.h"
#import "HaogeSpringTwelveTouchFlowShared.h"
@interface HaogeSpringTwelveTouchFlowBindingController : UITableViewController
+ (instancetype)haoge_springtwelve_touchflow_controllerWithTrigger:(NSString *)trigger title:(NSString *)title;
@end
@interface HaogeSpringTwelveTouchFlowSettingsController : UITableViewController
@property (nonatomic, copy) NSDictionary *haoge_springtwelve_touchflow_values;
@end
@implementation HaogeSpringTwelveTouchFlowSettingsController
- (instancetype)init {return [super initWithStyle:UITableViewStyleInsetGrouped];}
- (void)viewDidLoad {[super viewDidLoad];self.title=@"右侧上滑手势";}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];self.haoge_springtwelve_touchflow_values=haoge_springtwelve_touchflow_resolvedPreferences(haoge_springtwelve_touchflow_readPreferences());[self.tableView reloadData];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {(void)tableView;return 4;}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {(void)tableView;const NSInteger counts[]={1,2,2,3};return counts[section];}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {(void)tableView;return @[@"右侧上滑手势",@"手势绑定",@"行为",@"触发范围"][(NSUInteger)section];}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    (void)tableView;
    if(section==0)return @"默认关闭。与原 TouchFlow 使用独立配置；请勿同时启用其他占用右侧底部区域的手势插件。";
    if(section==1)return @"第二档启用时，仅在解锁竖屏下进入档位振动，松手执行当前档位；回退第一档时执行第一档。关闭第二档时保留原单档越线触发。锁屏仅支持第一档直接动作，不显示快捷面板。左侧和底部中间始终留给系统。";
    if(section==2)return @"震动：关闭、弱、中、强。锁屏执行默认关闭，开启也不会解除系统或目标应用的安全限制。Kayoko 需要另行安装并启用。";
    return @"第一档 60～200 pt，第二档 200～280 pt，第二档不小于第一档（同阈值时第二档优先）；右侧宽度 10%～33%。设置保存后发送专属刷新通知，不自动注销。";
}
- (NSDictionary *)haoge_springtwelve_touchflow_numeric:(NSInteger)row {
    return @[
        @{@"key":@"bottomDistance",@"title":@"第一档距离",@"min":@60,@"max":@200,@"suffix":@" pt"},
        @{@"key":@"bottomFarDistance",@"title":@"第二档距离",@"min":@200,@"max":@280,@"suffix":@" pt"},
        @{@"key":@"sidePercent",@"title":@"右侧区域宽度",@"min":@10,@"max":@33,@"suffix":@"%"}
    ][(NSUInteger)row];
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    (void)tableView;UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    NSDictionary *values=self.haoge_springtwelve_touchflow_values;
    if(path.section==0||(path.section==2&&path.row==1)) {
        NSString *key=path.section==0?@"enabled":@"allowLocked";
        cell.textLabel.text=path.section==0?@"启用右侧上滑手势":@"允许锁屏时执行";
        UISwitch *toggle=[UISwitch new];toggle.accessibilityIdentifier=key;toggle.on=[values[key] boolValue];
        [toggle addTarget:self action:@selector(haoge_springtwelve_touchflow_toggled:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView=toggle;cell.selectionStyle=UITableViewCellSelectionStyleNone;
    } else if(path.section==1) {
        NSString *trigger=haoge_springtwelve_touchflow_triggerIDs()[(NSUInteger)path.row];
        NSDictionary *binding=haoge_springtwelve_touchflow_binding(values,trigger);
        cell.textLabel.text=haoge_springtwelve_touchflow_triggerTitles()[(NSUInteger)path.row];
        cell.detailTextLabel.text=haoge_springtwelve_touchflow_bindingEnabled(binding)?haoge_springtwelve_touchflow_bindingSummary(binding):@"未启用";
        cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
    } else if(path.section==2) {
        cell.textLabel.text=@"震动大小";UISegmentedControl *levels=[[UISegmentedControl alloc] initWithItems:@[@"关闭",@"弱",@"中",@"强"]];
        levels.frame=CGRectMake(0,0,210,32);levels.selectedSegmentIndex=[values[@"hapticLevelV2"] integerValue];levels.accessibilityIdentifier=@"hapticLevelV2";
        [levels addTarget:self action:@selector(haoge_springtwelve_touchflow_hapticChanged:) forControlEvents:UIControlEventValueChanged];cell.accessoryView=levels;cell.selectionStyle=UITableViewCellSelectionStyleNone;
    } else {
        NSDictionary *field=[self haoge_springtwelve_touchflow_numeric:path.row];cell.textLabel.text=field[@"title"];
        cell.detailTextLabel.text=[NSString stringWithFormat:@"%@%@",values[field[@"key"]],field[@"suffix"]];cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
    }return cell;
}
- (void)haoge_springtwelve_touchflow_error:(NSString *)message {
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"设置未保存" message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];[self presentViewController:alert animated:YES completion:nil];
}
- (void)haoge_springtwelve_touchflow_save:(NSString *)key value:(id)value {
    NSError *error=nil;if(!haoge_springtwelve_touchflow_writePreference(key,value,&error)) [self haoge_springtwelve_touchflow_error:error.localizedDescription?:@"无法写入配置。"];
    self.haoge_springtwelve_touchflow_values=haoge_springtwelve_touchflow_resolvedPreferences(haoge_springtwelve_touchflow_readPreferences());[self.tableView reloadData];
}
- (void)haoge_springtwelve_touchflow_toggled:(UISwitch *)toggle {[self haoge_springtwelve_touchflow_save:toggle.accessibilityIdentifier value:@(toggle.on)];}
- (void)haoge_springtwelve_touchflow_hapticChanged:(UISegmentedControl *)control {[self haoge_springtwelve_touchflow_save:@"hapticLevelV2" value:@(control.selectedSegmentIndex)];}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    [tableView deselectRowAtIndexPath:path animated:YES];
    if(path.section==1) {
        [self.navigationController pushViewController:[HaogeSpringTwelveTouchFlowBindingController haoge_springtwelve_touchflow_controllerWithTrigger:haoge_springtwelve_touchflow_triggerIDs()[(NSUInteger)path.row] title:haoge_springtwelve_touchflow_triggerTitles()[(NSUInteger)path.row]] animated:YES];return;
    }
    if(path.section!=3)return;
    NSDictionary *field=[self haoge_springtwelve_touchflow_numeric:path.row];
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:field[@"title"] message:[NSString stringWithFormat:@"范围：%@～%@%@；第二档须大于第一档。",field[@"min"],field[@"max"],field[@"suffix"]] preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *input){input.keyboardType=UIKeyboardTypeDecimalPad;input.text=[self.haoge_springtwelve_touchflow_values[field[@"key"]] description];}];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf=self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
        (void)action;NSString *text=[alert.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];NSScanner *scanner=[NSScanner scannerWithString:text?:@""];double number=0;
        BOOL valid=[scanner scanDouble:&number]&&scanner.isAtEnd&&isfinite(number)&&number>=[field[@"min"] doubleValue]&&number<=[field[@"max"] doubleValue];
        NSDictionary *current=haoge_springtwelve_touchflow_resolvedPreferences(haoge_springtwelve_touchflow_readPreferences());
        double near=[current[@"bottomDistance"] doubleValue],far=[current[@"bottomFarDistance"] doubleValue];
        if([field[@"key"] isEqual:@"bottomDistance"])near=number;
        if([field[@"key"] isEqual:@"bottomFarDistance"])far=number;
        valid=valid&&far>=near;
        dispatch_async(dispatch_get_main_queue(),^{if(valid)[weakSelf haoge_springtwelve_touchflow_save:field[@"key"] value:@(number)];else[weakSelf haoge_springtwelve_touchflow_error:@"请输入范围内的有限数字，并确保第二档不小于第一档。"];} );
    }]];[self presentViewController:alert animated:YES completion:nil];
}
@end
// Future host detail entry; there is deliberately no PreferenceLoader registration.
@interface HaogeSpringTwelveTouchFlowRootListController ()
@property (nonatomic, strong) HaogeSpringTwelveTouchFlowSettingsController *haoge_springtwelve_touchflow_content;
@end
@implementation HaogeSpringTwelveTouchFlowRootListController
- (NSArray *)specifiers {return @[];}
- (void)viewDidLoad {
    [super viewDidLoad];self.title=@"右侧上滑手势";self.haoge_springtwelve_touchflow_content=[HaogeSpringTwelveTouchFlowSettingsController new];
    [self addChildViewController:self.haoge_springtwelve_touchflow_content];UIView *content=self.haoge_springtwelve_touchflow_content.view;content.frame=self.view.bounds;content.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:content];[self.haoge_springtwelve_touchflow_content didMoveToParentViewController:self];
}
@end
