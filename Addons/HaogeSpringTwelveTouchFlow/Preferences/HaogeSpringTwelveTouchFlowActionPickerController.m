#import "HaogeSpringTwelveTouchFlowPanelSettings.h"
#import "HaogeSpringTwelveTouchFlowStorage.h"
#import "HaogeSpringTwelveTouchFlowShared.h"
#import "HaogeSpringTwelveTouchFlowActions.h"

@interface HaogeSpringTwelveTouchFlowPanelActionPickerController ()
@property(nonatomic,copy)NSString *haoge_springtwelve_touchflow_trigger;
@property(nonatomic,strong)NSArray<NSDictionary *> *haoge_springtwelve_touchflow_existingItems;
@property(nonatomic,strong)NSMutableSet<NSString *> *haoge_springtwelve_touchflow_selectedIDs;
@property(nonatomic,strong)NSArray<NSDictionary *> *haoge_springtwelve_touchflow_pendingEntries;
@property(nonatomic,strong)NSMutableArray<NSDictionary *> *haoge_springtwelve_touchflow_pendingItems;
@property(nonatomic,assign)NSUInteger haoge_springtwelve_touchflow_pendingIndex;
+ (instancetype)haoge_springtwelve_touchflow_controllerForTrigger:(NSString *)trigger existingItems:(NSArray<NSDictionary *> *)items;
@end

@implementation HaogeSpringTwelveTouchFlowPanelActionPickerController
+ (instancetype)haoge_springtwelve_touchflow_controllerForTrigger:(NSString *)trigger existingItems:(NSArray<NSDictionary *> *)items {
    HaogeSpringTwelveTouchFlowPanelActionPickerController *controller=[[self alloc] initWithStyle:UITableViewStyleInsetGrouped];
    controller.haoge_springtwelve_touchflow_trigger=[trigger copy];controller.haoge_springtwelve_touchflow_existingItems=[items copy]?:@[];controller.haoge_springtwelve_touchflow_selectedIDs=[NSMutableSet set];return controller;
}
- (void)viewDidLoad {
    [super viewDidLoad];self.title=@"添加动作";
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"保存所选" style:UIBarButtonItemStyleDone target:self action:@selector(haoge_springtwelve_touchflow_saveSelection)];
}
- (NSArray<NSDictionary *> *)haoge_springtwelve_touchflow_candidates {
    NSSet *existing=[NSSet setWithArray:[self.haoge_springtwelve_touchflow_existingItems valueForKey:@"action"]];NSMutableArray *result=[NSMutableArray array];
    for(NSDictionary *entry in haoge_springtwelve_touchflow_actionCatalog())if(![existing containsObject:entry[@"identifier"]])[result addObject:entry];
    return result;
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {(void)tableView;return 1;}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {(void)tableView;(void)section;return (NSInteger)self.haoge_springtwelve_touchflow_candidates.count;}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {(void)tableView;(void)section;return @"点按可多选，再点一次取消勾选；最后点右上角“保存所选”。已加入面板的功能不会重复显示，只提供本模块固定的八个动作。";}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    (void)tableView;NSDictionary *entry=self.haoge_springtwelve_touchflow_candidates[(NSUInteger)path.row];UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.text=entry[@"title"];cell.detailTextLabel.text=entry[@"detail"];cell.textLabel.font=[UIFont systemFontOfSize:16 weight:UIFontWeightMedium];cell.detailTextLabel.textColor=UIColor.secondaryLabelColor;
    cell.imageView.image=[UIImage systemImageNamed:haoge_springtwelve_touchflow_actionSymbol(entry[@"identifier"])];cell.imageView.tintColor=UIColor.systemBlueColor;
    cell.accessoryType=[self.haoge_springtwelve_touchflow_selectedIDs containsObject:entry[@"identifier"]]?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    [tableView deselectRowAtIndexPath:path animated:YES];NSDictionary *entry=self.haoge_springtwelve_touchflow_candidates[(NSUInteger)path.row];NSString *identifier=entry[@"identifier"];
    if([self.haoge_springtwelve_touchflow_selectedIDs containsObject:identifier])[self.haoge_springtwelve_touchflow_selectedIDs removeObject:identifier];else [self.haoge_springtwelve_touchflow_selectedIDs addObject:identifier];
    self.navigationItem.rightBarButtonItem.title=[NSString stringWithFormat:@"保存所选 (%lu)",(unsigned long)self.haoge_springtwelve_touchflow_selectedIDs.count];
    [tableView reloadRowsAtIndexPaths:@[path] withRowAnimation:UITableViewRowAnimationNone];
}
- (void)haoge_springtwelve_touchflow_writePendingItems {
    NSDictionary *values=haoge_springtwelve_touchflow_readPreferences();id raw=values[HaogeSpringTwelveTouchFlowBindingsKey];NSMutableDictionary *bindings=[raw isKindOfClass:NSDictionary.class]?[raw mutableCopy]:[NSMutableDictionary dictionary];NSMutableDictionary *binding=[haoge_springtwelve_touchflow_binding(values,self.haoge_springtwelve_touchflow_trigger) mutableCopy];binding[@"panelItems"]=haoge_springtwelve_touchflow_panelItems(self.haoge_springtwelve_touchflow_pendingItems?:@[]);bindings[self.haoge_springtwelve_touchflow_trigger]=binding;NSError *error=nil;
    if(!haoge_springtwelve_touchflow_writePreference(HaogeSpringTwelveTouchFlowBindingsKey,bindings,&error)){UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"设置未保存" message:error.localizedDescription?:@"无法写入配置。" preferredStyle:UIAlertControllerStyleAlert];[alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];[self presentViewController:alert animated:YES completion:nil];return;}
    [self.navigationController popViewControllerAnimated:YES];
}
- (void)haoge_springtwelve_touchflow_promptForNextSelection {
    for (NSDictionary *entry in self.haoge_springtwelve_touchflow_pendingEntries) [self.haoge_springtwelve_touchflow_pendingItems addObject:@{@"id":NSUUID.UUID.UUIDString,@"action":entry[@"identifier"]}];
    [self haoge_springtwelve_touchflow_writePendingItems];
}
- (void)haoge_springtwelve_touchflow_saveSelection {
    if(!self.haoge_springtwelve_touchflow_selectedIDs.count)return;
    NSDictionary *values=haoge_springtwelve_touchflow_readPreferences();NSDictionary *currentBinding=haoge_springtwelve_touchflow_binding(values,self.haoge_springtwelve_touchflow_trigger);NSArray *current=haoge_springtwelve_touchflow_panelItems(currentBinding[@"panelItems"]);
    self.haoge_springtwelve_touchflow_pendingItems=[current mutableCopy];NSMutableSet *existing=[NSMutableSet setWithArray:[current valueForKey:@"action"]];
    NSMutableArray *selectedEntries=[NSMutableArray array];for(NSDictionary *entry in haoge_springtwelve_touchflow_actionCatalog()){NSString *identifier=entry[@"identifier"];if([self.haoge_springtwelve_touchflow_selectedIDs containsObject:identifier]&&![existing containsObject:identifier])[selectedEntries addObject:entry];}
    self.haoge_springtwelve_touchflow_pendingEntries=selectedEntries;
    if(self.haoge_springtwelve_touchflow_pendingItems.count+self.haoge_springtwelve_touchflow_pendingEntries.count>8){UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"超过面板上限" message:@"一个面板最多添加 8 个动作。" preferredStyle:UIAlertControllerStyleAlert];[alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];[self presentViewController:alert animated:YES completion:nil];return;}
    self.haoge_springtwelve_touchflow_pendingIndex=0;[self haoge_springtwelve_touchflow_promptForNextSelection];
}
@end
