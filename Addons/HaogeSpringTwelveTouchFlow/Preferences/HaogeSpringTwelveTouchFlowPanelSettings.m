#import "HaogeSpringTwelveTouchFlowPanelSettings.h"
#import "HaogeSpringTwelveTouchFlowPanelModel.h"
#import "HaogeSpringTwelveTouchFlowStorage.h"
#import "HaogeSpringTwelveTouchFlowShared.h"
#import <math.h>

static void haoge_springtwelve_touchflow_panelError(UIViewController *controller,NSError *error) {
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"设置未保存" message:error.localizedDescription?:@"无法写入配置。" preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];[controller presentViewController:alert animated:YES completion:nil];
}
@interface HaogeSpringTwelveTouchFlowPanelItemsController ()
@property (nonatomic, copy) NSString *haoge_springtwelve_touchflow_trigger;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *haoge_springtwelve_touchflow_items;
@end
@implementation HaogeSpringTwelveTouchFlowPanelItemsController
+ (instancetype)haoge_springtwelve_touchflow_controllerWithTrigger:(NSString *)trigger {
    HaogeSpringTwelveTouchFlowPanelItemsController *controller=[[self alloc] initWithStyle:UITableViewStyleInsetGrouped];controller.haoge_springtwelve_touchflow_trigger=trigger;return controller;
}
- (void)viewDidLoad {
    [super viewDidLoad];self.title=@"面板动作";self.navigationItem.rightBarButtonItems=@[
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(haoge_springtwelve_touchflow_add)],self.editButtonItem];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];self.haoge_springtwelve_touchflow_items=[haoge_springtwelve_touchflow_panelItems(haoge_springtwelve_touchflow_binding(haoge_springtwelve_touchflow_readPreferences(),self.haoge_springtwelve_touchflow_trigger)[@"panelItems"]) mutableCopy];[self.tableView reloadData];
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { (void)tableView;(void)section;return (NSInteger)self.haoge_springtwelve_touchflow_items.count; }
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    (void)tableView;return @"点击 ＋ 后可勾选多个动作并一次保存；已添加的功能不可重复。最多 8 项，长按右侧排序柄调整顺序。";
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    (void)tableView;NSDictionary *item=self.haoge_springtwelve_touchflow_items[(NSUInteger)path.row];
    UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.text=haoge_springtwelve_touchflow_panelItemTitle(item);cell.detailTextLabel.text=haoge_springtwelve_touchflow_actionTitle(item[@"action"]);
    cell.imageView.image=[UIImage systemImageNamed:[item[@"symbol"] length]?item[@"symbol"]:haoge_springtwelve_touchflow_actionSymbol(item[@"action"])];
    cell.accessoryType=UITableViewCellAccessoryNone;return cell;
}
- (BOOL)haoge_springtwelve_touchflow_saveItems:(NSArray *)items {
    NSDictionary *values=haoge_springtwelve_touchflow_readPreferences();id saved=values[HaogeSpringTwelveTouchFlowBindingsKey];
    NSMutableDictionary *bindings=[saved isKindOfClass:[NSDictionary class]]?[saved mutableCopy]:[NSMutableDictionary dictionary];
    NSMutableDictionary *binding=[haoge_springtwelve_touchflow_binding(values,self.haoge_springtwelve_touchflow_trigger) mutableCopy];binding[@"panelItems"]=haoge_springtwelve_touchflow_panelItems(items);bindings[self.haoge_springtwelve_touchflow_trigger]=binding;
    NSError *error=nil;
    if (!haoge_springtwelve_touchflow_writePreference(HaogeSpringTwelveTouchFlowBindingsKey,bindings,&error)) { haoge_springtwelve_touchflow_panelError(self,error);[self.tableView reloadData];return NO; }
    self.haoge_springtwelve_touchflow_items=[binding[@"panelItems"] mutableCopy];[self.tableView reloadData];return YES;
}
- (void)haoge_springtwelve_touchflow_add {
    HaogeSpringTwelveTouchFlowPanelActionPickerController *picker=[HaogeSpringTwelveTouchFlowPanelActionPickerController haoge_springtwelve_touchflow_controllerForTrigger:self.haoge_springtwelve_touchflow_trigger existingItems:self.haoge_springtwelve_touchflow_items];
    [self.navigationController pushViewController:picker animated:YES];
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    [tableView deselectRowAtIndexPath:path animated:YES];
}
- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)path { (void)tableView;(void)path;return YES; }
- (BOOL)tableView:(UITableView *)tableView canMoveRowAtIndexPath:(NSIndexPath *)path { (void)tableView;(void)path;return YES; }
- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)path {
    (void)tableView;if (style!=UITableViewCellEditingStyleDelete) return;NSMutableArray *items=[self.haoge_springtwelve_touchflow_items mutableCopy];[items removeObjectAtIndex:(NSUInteger)path.row];[self haoge_springtwelve_touchflow_saveItems:items];
}
- (void)tableView:(UITableView *)tableView moveRowAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
    (void)tableView;NSMutableArray *items=[self.haoge_springtwelve_touchflow_items mutableCopy];NSDictionary *item=items[(NSUInteger)from.row];[items removeObjectAtIndex:(NSUInteger)from.row];[items insertObject:item atIndex:(NSUInteger)to.row];[self haoge_springtwelve_touchflow_saveItems:items];
}
@end

