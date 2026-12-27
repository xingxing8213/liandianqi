#import <UIKit/UIKit.h>
#import <Preferences/Preferences.h>
#import <objc/message.h>
#import <dlfcn.h>

static NSString * const kLBBPrefsSuite = @"com.laobeibei.clicker";
static NSString * const kLBBSelectedKey = @"SelectedApps";
static NSString * const kLBBDisabledBundle = @"com.laobeibei.clicker.disabled";

@interface LSApplicationWorkspace : NSObject
+ (id)defaultWorkspace;
- (NSArray *)allInstalledApplications;
@end
@interface LBBRootListController : PSListController
@property(nonatomic,strong) NSMutableArray<NSString *> *selectedApps;
@end
@implementation LBBRootListController
- (NSUserDefaults *)lbbDefaults { return [[NSUserDefaults alloc] initWithSuiteName:kLBBPrefsSuite]; }
- (void)loadSelection {
    NSArray *saved=[[self lbbDefaults] arrayForKey:kLBBSelectedKey]; self.selectedApps=[NSMutableArray array];
    for(id obj in saved) if([obj isKindOfClass:NSString.class]) [self.selectedApps addObject:obj];
}
- (void)saveSelection {
    NSUserDefaults *d=[self lbbDefaults]; [d setObject:self.selectedApps.copy forKey:kLBBSelectedKey]; [d synchronize];
    NSArray *bundles=self.selectedApps.count?self.selectedApps.copy:@[kLBBDisabledBundle];
    NSDictionary *root=@{@"Filter":@{@"Bundles":bundles}};
    NSData *data=[NSPropertyListSerialization dataWithPropertyList:root format:NSPropertyListXMLFormat_v1_0 options:0 error:nil];
    NSString *path=[self tweakPath]; if(!data||!path)return;
    [data writeToFile:path atomically:YES];
}
- (NSString *)tweakPath {
    NSString *p=[NSBundle bundleForClass:self.class].bundlePath;
    NSString *root=[[p stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
    root=[root stringByDeletingLastPathComponent];
    NSString *dir=[root stringByAppendingPathComponent:@"usr/lib/TweakInject"];
    if(![[NSFileManager defaultManager] fileExistsAtPath:dir]) dir=@"/var/jb/usr/lib/TweakInject";
    return [dir stringByAppendingPathComponent:@"LaoBeiBeiClicker.plist"];
}
- (NSArray *)apps {
    dlopen("/System/Library/PrivateFrameworks/MobileCoreServices.framework/MobileCoreServices",RTLD_LAZY);
    Class c=NSClassFromString(@"LSApplicationWorkspace"); id ws=c?((id(*)(id,SEL))objc_msgSend)(c,sel_registerName("defaultWorkspace")):nil;
    NSArray *raw=[ws respondsToSelector:@selector(allInstalledApplications)]?[ws allInstalledApplications]:@[]; NSMutableArray *out=[NSMutableArray array];
    for(id a in raw){ NSString *bid=[a respondsToSelector:sel_registerName("bundleIdentifier")]?((id(*)(id,SEL))objc_msgSend)(a,sel_registerName("bundleIdentifier")):nil;
        NSString *name=[a respondsToSelector:sel_registerName("localizedName")]?((id(*)(id,SEL))objc_msgSend)(a,sel_registerName("localizedName")):nil;
        if(!bid.length||[bid hasPrefix:@"com.apple."]||[bid isEqual:@"com.laobeibei.clicker"]||[bid isEqual:@"com.laobeibei.clicker.prefs"])continue;
        [out addObject:@{@"id":bid,@"name":name.length?name:bid}]; }
    [out sortUsingComparator:^NSComparisonResult(NSDictionary*a,NSDictionary*b){return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];}]; return out;
}
- (NSArray *)specifiers {
 if(!_specifiers){[self loadSelection]; NSMutableArray *s=[NSMutableArray array];
  PSSpecifier *g=[PSSpecifier groupSpecifierWithName:@"APP 注入管理"]; [g setProperty:@"在已安装 APP 列表勾选后启用注入；切换后请彻底退出并重开目标 APP。" forKey:@"footerText"]; [s addObject:g];
  PSSpecifier *all=[PSSpecifier preferenceSpecifierNamed:@"已安装 APP · 选择注入目标" target:self set:NULL get:NULL detail:NSClassFromString(@"LBBInstalledAppsController") cell:PSLinkCell edit:nil]; [all setProperty:@"已安装 APP" forKey:@"label"]; [all setProperty:@"LBBInstalledAppsController" forKey:@"detailControllerClass"]; [s addObject:all];
  PSSpecifier *chosen=[PSSpecifier preferenceSpecifierNamed:@"APP · 已勾选" target:self set:NULL get:NULL detail:NSClassFromString(@"LBBSelectedAppsController") cell:PSLinkCell edit:nil]; [chosen setProperty:@"已勾选 APP" forKey:@"label"]; [chosen setProperty:@"LBBSelectedAppsController" forKey:@"detailControllerClass"]; [s addObject:chosen];
  _specifiers=s; } return _specifiers;
}
@end

@interface LBBRootListController (LBBAppData)
- (NSArray *)apps;
@end
@interface LBBAppListController : PSListController <UISearchBarDelegate>
@property(nonatomic,strong) NSArray *allApps; @property(nonatomic,strong) NSArray *visibleApps; @property(nonatomic,strong) UISearchBar *searchBar; @property(nonatomic) BOOL selectedOnly;
@end
@implementation LBBAppListController
- (void)viewDidLoad { [super viewDidLoad]; self.title=self.selectedOnly?@"已勾选 APP":@"已安装 APP"; self.allApps=[(LBBRootListController*)self.rootController apps]; [self rebuild:@""]; self.searchBar=[[UISearchBar alloc]init]; self.searchBar.placeholder=@"搜索 APP 名称或 Bundle ID"; self.searchBar.delegate=self; self.tableView.tableHeaderView=self.searchBar; }
- (LBBRootListController*)rootController { UIViewController *c=self; while(c&&![c isKindOfClass:LBBRootListController.class]) c=c.parentViewController; return (id)c; }
- (void)rebuild:(NSString*)q { LBBRootListController *r=[self rootController]; if(!r.selectedApps)[r loadSelection]; NSMutableArray *a=[NSMutableArray array]; for(NSDictionary*x in r.apps){BOOL selected=[r.selectedApps containsObject:x[@"id"]]; if(self.selectedOnly&&!selected)continue; NSString *n=x[@"name"],*b=x[@"id"]; if(q.length&&[n rangeOfString:q options:NSCaseInsensitiveSearch].location==NSNotFound&&[b rangeOfString:q options:NSCaseInsensitiveSearch].location==NSNotFound)continue; [a addObject:x];} self.visibleApps=a; [self.tableView reloadData]; }
- (void)searchBar:(UISearchBar*)bar textDidChange:(NSString*)text {[self rebuild:text];}
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s{return self.visibleApps.count;}
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)i { UITableViewCell*c=[t dequeueReusableCellWithIdentifier:@"LBBApp"]; if(!c)c=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"LBBApp"]; NSDictionary*x=self.visibleApps[i.row]; c.textLabel.text=x[@"name"]; c.textLabel.numberOfLines=1; c.textLabel.adjustsFontSizeToFitWidth=YES; c.textLabel.minimumScaleFactor=.72; c.detailTextLabel.text=x[@"id"]; c.detailTextLabel.numberOfLines=1; c.detailTextLabel.adjustsFontSizeToFitWidth=YES; c.imageView.image=[UIImage imageNamed:@"AppIcon60x60"] ?: [UIImage systemImageNamed:@"app"];
 LBBRootListController*r=[self rootController]; BOOL yes=[r.selectedApps containsObject:x[@"id"]]; c.accessoryType=yes?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone; return c; }
- (void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)i { NSDictionary*x=self.visibleApps[i.row]; LBBRootListController*r=[self rootController]; if(!r.selectedApps)[r loadSelection]; NSString*b=x[@"id"]; if([r.selectedApps containsObject:b])[r.selectedApps removeObject:b];else [r.selectedApps addObject:b]; [r saveSelection]; [t deselectRowAtIndexPath:i animated:YES]; [self rebuild:self.searchBar.text?:@""]; }
@end
@interface LBBInstalledAppsController:LBBAppListController @end
@implementation LBBInstalledAppsController @end
@interface LBBSelectedAppsController:LBBAppListController @end
@implementation LBBSelectedAppsController
- (void)viewDidLoad { self.selectedOnly=YES; [super viewDidLoad]; }
@end

@interface LBBRootListController (LBBSelection)
- (void)loadSelection;
- (void)saveSelection;
@end
