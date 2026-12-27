#import <UIKit/UIKit.h>
#import <Preferences/Preferences.h>
#import <objc/message.h>
#import <dlfcn.h>

static NSString * const kLBBPrefsSuite = @"com.laobeibei.clicker";
static NSString * const kLBBSelectedKey = @"SelectedApps";
static NSString * const kLBBDisabledBundle = @"com.laobeibei.clicker.disabled";

@interface LSApplicationProxy : NSObject
- (NSString *)bundleIdentifier;
- (NSString *)localizedName;
- (NSString *)applicationType;
@end

@interface LSApplicationWorkspace : NSObject
+ (id)defaultWorkspace;
- (NSArray *)allInstalledApplications;
@end

@interface LBBRootListController : PSListController
@property (nonatomic, strong) NSMutableArray<NSString *> *selectedApps;
@end

@implementation LBBRootListController

- (NSUserDefaults *)lbbDefaults {
    return [[NSUserDefaults alloc] initWithSuiteName:kLBBPrefsSuite];
}

- (void)loadSelection {
    NSArray *saved = [[self lbbDefaults] arrayForKey:kLBBSelectedKey];
    self.selectedApps = [NSMutableArray array];
    for (id obj in saved) {
        if ([obj isKindOfClass:[NSString class]]) [self.selectedApps addObject:obj];
    }
}

- (void)saveSelection {
    NSUserDefaults *defs = [self lbbDefaults];
    [defs setObject:[self.selectedApps copy] forKey:kLBBSelectedKey];
    [defs synchronize];
    [self writeFilterPlist];
}

- (NSString *)tweakInjectDirectory {
    NSBundle *bundle = [NSBundle bundleForClass:[LBBRootListController class]];
    NSString *bundlePath = [bundle bundlePath];
    // <jbroot>/Library/PreferenceBundles/LaoBeiBeiClickerPrefs.bundle
    NSString *jbroot = [[[bundlePath stringByDeletingLastPathComponent] stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
    NSString *dir = [jbroot stringByAppendingPathComponent:@"usr/lib/TweakInject"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:dir]) {
        NSString *fallback = @"/var/jb/usr/lib/TweakInject";
        if ([[NSFileManager defaultManager] fileExistsAtPath:fallback]) dir = fallback;
    }
    return dir;
}

- (void)writeFilterPlist {
    NSArray *bundles = [self.selectedApps copy];
    if (bundles.count == 0) bundles = @[kLBBDisabledBundle];
    NSDictionary *root = @{ @"Filter": @{ @"Bundles": bundles } };
    NSError *error = nil;
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:root
                                                              format:NSPropertyListXMLFormat_v1_0
                                                             options:0
                                                               error:&error];
    if (!data) return;
    NSString *path = [[self tweakInjectDirectory] stringByAppendingPathComponent:@"LaoBeiBeiClicker.plist"];
    BOOL ok = NO;
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
    if (fh) {
        @try {
            [fh truncateFileAtOffset:0];
            [fh writeData:data];
            [fh closeFile];
            ok = YES;
        } @catch (__unused NSException *e) {
            ok = NO;
        }
    }
    if (!ok) {
        ok = [data writeToFile:path atomically:NO];
    }
    if (!ok) {
        [[NSFileManager defaultManager] createDirectoryAtPath:[self tweakInjectDirectory]
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:nil];
        [data writeToFile:path atomically:NO];
    }
}

- (NSArray *)installedApps {
    static NSArray *cached = nil;
    if (cached) return cached;

    // MobileCoreServices 通常已被偏好设置进程加载；保险起见手动 dlopen 一次。
    dlopen("/System/Library/PrivateFrameworks/MobileCoreServices.framework/MobileCoreServices", RTLD_LAZY);
    Class wsClass = NSClassFromString(@"LSApplicationWorkspace");
    NSMutableArray *result = [NSMutableArray array];
    if (wsClass) {
        id ws = ((id (*)(id, SEL))objc_msgSend)(wsClass, sel_registerName("defaultWorkspace"));
        NSArray *apps = nil;
        if ([ws respondsToSelector:sel_registerName("allInstalledApplications")]) {
            apps = ((id (*)(id, SEL))objc_msgSend)(ws, sel_registerName("allInstalledApplications"));
        }
        for (id app in apps) {
            NSString *bid = nil, *name = nil;
            if ([app respondsToSelector:sel_registerName("bundleIdentifier")]) {
                bid = ((id (*)(id, SEL))objc_msgSend)(app, sel_registerName("bundleIdentifier"));
            }
            if ([app respondsToSelector:sel_registerName("localizedName")]) {
                name = ((id (*)(id, SEL))objc_msgSend)(app, sel_registerName("localizedName"));
            }
            if (![bid isKindOfClass:[NSString class]] || bid.length == 0) continue;
            if ([bid hasPrefix:@"com.apple."]) continue;
            if ([bid isEqualToString:@"com.laobeibei.clicker"] ||
                [bid isEqualToString:@"com.laobeibei.clicker.prefs"]) continue;
            if (![name isKindOfClass:[NSString class]] || name.length == 0) name = bid;
            [result addObject:@{ @"bundleID": bid, @"name": name }];
        }
    }
    [result sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"name"] localizedCaseInsensitiveCompare:b[@"name"]];
    }];
    cached = [result copy];
    return cached;
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        [self loadSelection];
        NSMutableArray *specs = [NSMutableArray array];
        PSSpecifier *group = [PSSpecifier groupSpecifierWithName:@"已安装的 APP"];
        [group setProperty:@"勾选需要注入连点器的 App。切换后请先彻底划掉目标 App 再重新打开（首次开启建议重启桌面）。" forKey:@"footerText"];
        [specs addObject:group];

        NSArray *apps = [self installedApps];
        if (apps.count == 0) {
            PSSpecifier *empty = [PSSpecifier preferenceSpecifierNamed:@"未读取到已安装的 App，请重新打开设置"

                                                                 target:self
                                                                    set:NULL
                                                                    get:NULL
                                                                 detail:nil
                                                                   cell:PSStaticTextCell
                                                                   edit:nil];
            [specs addObject:empty];
        }
        for (NSDictionary *app in apps) {
            NSString *bid = app[@"bundleID"];
            NSString *name = app[@"name"];
            PSSpecifier *sp = [PSSpecifier preferenceSpecifierNamed:name
                                                              target:self
                                                                 set:@selector(setPref:specifier:)
                                                                 get:@selector(readPref:)
                                                              detail:nil
                                                                cell:PSSwitchCell
                                                                edit:nil];
            [sp setProperty:bid forKey:@"bundleID"];
            [sp setProperty:bid forKey:@"key"];
            [specs addObject:sp];
        }
        _specifiers = specs;
    }
    return _specifiers;
}

- (id)readPref:(PSSpecifier *)specifier {
    NSString *bid = [specifier propertyForKey:@"bundleID"];
    if (!bid) bid = [specifier identifier];
    return @([self.selectedApps containsObject:bid]);
}

- (void)setPref:(id)value specifier:(PSSpecifier *)specifier {
    NSString *bid = [specifier propertyForKey:@"bundleID"];
    if (!bid) bid = [specifier identifier];
    if (!bid) return;
    BOOL on = [value respondsToSelector:@selector(boolValue)] ? [value boolValue] : NO;
    if (on) {
        if (![self.selectedApps containsObject:bid]) [self.selectedApps addObject:bid];
    } else {
        [self.selectedApps removeObject:bid];
    }
    [self saveSelection];
}

@end
