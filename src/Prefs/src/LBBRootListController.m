#import <UIKit/UIKit.h>
#import <Preferences/Preferences.h>
#import <objc/message.h>
#import <dlfcn.h>

static NSString * const kSuite = @"com.laobeibei.clicker";
static NSString * const kSelectedKey = @"SelectedApps";
static NSString * const kDisabledBundle = @"com.laobeibei.clicker.disabled";

@interface LSApplicationWorkspace : NSObject
+ (id)defaultWorkspace;
- (NSArray *)allInstalledApplications;
@end
@interface LBBRootListController : PSListController @end

static NSMutableArray<NSString *> *LBBSelection(void) {
    NSArray *saved = [[NSUserDefaults standardUserDefaults] arrayForKey:@"__unused__"];
    (void)saved;
    NSUserDefaults *d = [[NSUserDefaults alloc] initWithSuiteName:kSuite];
    NSArray *items = [d arrayForKey:kSelectedKey];
    NSMutableArray *out = [NSMutableArray array];
    for (id x in items) if ([x isKindOfClass:NSString.class]) [out addObject:x];
    return out;
}
static NSString *LBBFilterPath(void) {
    NSString *bundle = [NSBundle bundleForClass:LBBRootListController.class].bundlePath;
    NSString *root = [[[bundle stringByDeletingLastPathComponent] stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
    NSString *dir = [root stringByAppendingPathComponent:@"usr/lib/TweakInject"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:dir]) dir=@"/var/jb/usr/lib/TweakInject";
    return [dir stringByAppendingPathComponent:@"LaoBeiBeiClicker.plist"];
}
static void LBBSaveSelection(NSArray *selected) {
    NSUserDefaults *d=[[NSUserDefaults alloc] initWithSuiteName:kSuite]; [d setObject:selected forKey:kSelectedKey]; [d synchronize];
    NSDictionary *plist=@{@"Filter":@{@"Bundles":selected.count?selected:@[kDisabledBundle]}};
    NSData *data=[NSPropertyListSerialization dataWithPropertyList:plist format:NSPropertyListXMLFormat_v1_0 options:0 error:nil];
    if(data) [data writeToFile:LBBFilterPath() atomically:YES];
}
static NSArray *LBBInstalledApps(void) {
    static NSArray *cache; static dispatch_once_t once;
    dispatch_once(&once, ^{
        dlopen("/System/Library/PrivateFrameworks/MobileCoreServices.framework/MobileCoreServices",RTLD_LAZY);
        Class cls=NSClassFromString(@"LSApplicationWorkspace"); id ws=cls?((id(*)(id,SEL))objc_msgSend)(cls,sel_registerName("defaultWorkspace")):nil;
        NSArray *raw=[ws respondsToSelector:@selector(allInstalledApplications)]?[ws allInstalledApplications]:@[]; NSMutableArray *list=[NSMutableArray array];
        for(id app in raw){
            NSString *bid=[app respondsToSelector:sel_registerName("bundleIdentifier")]?((id(*)(id,SEL))objc_msgSend)(app,sel_registerName("bundleIdentifier")):nil;
            NSString *name=[app respondsToSelector:sel_registerName("localizedName")]?((id(*)(id,SEL))objc_msgSend)(app,sel_registerName("localizedName")):nil;
            if(!bid.length||[bid hasPrefix:@"com.apple."]||[bid isEqual:@"com.laobeibei.clicker"]||[bid isEqual:@"com.laobeibei.clicker.prefs"])continue;
            NSData *icon=nil; SEL iconSel=sel_registerName("iconDataForVariant:withOptions:");
            if([app respondsToSelector:iconSel]) icon=((id(*)(id,SEL,NSInteger,id))objc_msgSend)(app,iconSel,2,@{});
            UIImage *image=icon.length?[UIImage imageWithData:icon]:nil;
            if(image){ UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc]initWithSize:CGSizeMake(44,44)]; image=[renderer imageWithActions:^(UIGraphicsImageRendererContext*c){[image drawInRect:CGRectMake(0,0,44,44)];}]; }
            [list addObject:@{@"id":bid,@"name":name.length?name:bid,@"icon":image?:[UIImage systemImageNamed:@"app"]}];
        }
        [list sortUsingComparator:^NSComparisonResult(NSDictionary*a,NSDictionary*b){return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];}]; cache=[list copy];
    }); return cache?:@[];
}

@implementation LBBRootListController
- (NSArray *)specifiers {
    if(!_specifiers){ NSMutableArray*s=[NSMutableArray array]; PSSpecifier*g=[PSSpecifier groupSpecifierWithName:@"APP 注入管理"];
        [g setProperty:@"在已安装 APP 列表中选择注入目标；切换后请彻底退出并重新打开目标 APP。" forKey:@"footerText"]; [s addObject:g];
        PSSpecifier*a=[PSSpecifier preferenceSpecifierNamed:@"已安装 APP" target:self set:NULL get:NULL detail:NSClassFromString(@"LBBInstalledAppsController") cell:PSLinkCell edit:nil]; [s addObject:a];
        PSSpecifier*b=[PSSpecifier preferenceSpecifierNamed:@"已勾选 APP" target:self set:NULL get:NULL detail:NSClassFromString(@"LBBSelectedAppsController") cell:PSLinkCell edit:nil]; [s addObject:b]; _specifiers=s;
    } return _specifiers;
}
@end

@interface LBBAppListController : PSListController <UISearchBarDelegate>
@property(nonatomic) BOOL selectedOnly; @property(nonatomic,strong) UISearchBar *searchBar; @property(nonatomic,strong) NSArray *rows;
@end
@implementation LBBAppListController
- (void)viewDidLoad { [super viewDidLoad]; self.title=self.selectedOnly?@"已勾选 APP":@"已安装 APP"; self.searchBar=[[UISearchBar alloc]init]; self.searchBar.placeholder=@"搜索 APP 名称或 Bundle ID"; self.searchBar.delegate=self; self.tableView.tableHeaderView=self.searchBar; [self updateRows:@""]; }
- (void)updateRows:(NSString*)query { NSArray*selected=LBBSelection(); NSMutableArray*out=[NSMutableArray array]; for(NSDictionary*a in LBBInstalledApps()){NSString*bid=a[@"id"],*name=a[@"name"]; BOOL on=[selected containsObject:bid]; if(self.selectedOnly&&!on)continue; if(query.length&&[name rangeOfString:query options:NSCaseInsensitiveSearch].location==NSNotFound&&[bid rangeOfString:query options:NSCaseInsensitiveSearch].location==NSNotFound)continue; [out addObject:a];} self.rows=out; [self.tableView reloadData]; }
- (void)searchBar:(UISearchBar*)searchBar textDidChange:(NSString*)text {[self updateRows:text?:@""];}
- (NSInteger)tableView:(UITableView*)tableView numberOfRowsInSection:(NSInteger)section{return self.rows.count;}
- (CGFloat)tableView:(UITableView*)tableView heightForRowAtIndexPath:(NSIndexPath*)indexPath{return 58;}
- (UITableViewCell*)tableView:(UITableView*)tableView cellForRowAtIndexPath:(NSIndexPath*)indexPath { UITableViewCell*c=[tableView dequeueReusableCellWithIdentifier:@"LBBAppCell"]; if(!c)c=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"LBBAppCell"]; NSDictionary*a=self.rows[indexPath.row]; c.textLabel.text=a[@"name"]; c.textLabel.numberOfLines=1; c.textLabel.adjustsFontSizeToFitWidth=YES; c.textLabel.minimumScaleFactor=.7; c.detailTextLabel.text=a[@"id"]; c.detailTextLabel.numberOfLines=1; c.detailTextLabel.adjustsFontSizeToFitWidth=YES; c.imageView.image=a[@"icon"]; c.imageView.layer.cornerRadius=9; c.imageView.clipsToBounds=YES; c.accessoryType=[LBBSelection() containsObject:a[@"id"]]?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone; return c; }
- (void)tableView:(UITableView*)tableView didSelectRowAtIndexPath:(NSIndexPath*)indexPath { NSDictionary*a=self.rows[indexPath.row]; NSMutableArray*s=LBBSelection(); NSString*bid=a[@"id"]; if([s containsObject:bid])[s removeObject:bid];else[s addObject:bid]; LBBSaveSelection(s); [tableView deselectRowAtIndexPath:indexPath animated:YES]; [self updateRows:self.searchBar.text?:@""]; }
@end
@interface LBBInstalledAppsController : LBBAppListController @end
@implementation LBBInstalledAppsController @end
@interface LBBSelectedAppsController : LBBAppListController @end
@implementation LBBSelectedAppsController
- (void)viewDidLoad { self.selectedOnly=YES; [super viewDidLoad]; }
@end
