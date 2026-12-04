#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

static NSString * const kModRegionKey      = @"MyTikTokMod_Region";
static NSString * const kModMccMncKey      = @"MyTikTokMod_MccMnc";
static NSString * const kModNoWatermarkKey = @"MyTikTokMod_NoWatermark";
static NSString * const kModMaterial3Key   = @"MyTikTokMod_Material3";

static NSString *getTargetRegion() {
    return [[NSUserDefaults standardUserDefaults] stringForKey:kModRegionKey] ?: @"US";
}

static NSString *getTargetMccMnc() {
    return [[NSUserDefaults standardUserDefaults] stringForKey:kModMccMncKey] ?: @"310410";
}

static BOOL isNoWatermarkEnabled() {
    if ([[NSUserDefaults standardUserDefaults] objectForKey:kModNoWatermarkKey] == nil) return YES;
    return [[NSUserDefaults standardUserDefaults] boolForKey:kModNoWatermarkKey];
}

static BOOL isMaterial3Enabled() {
    if ([[NSUserDefaults standardUserDefaults] objectForKey:kModMaterial3Key] == nil) return YES;
    return [[NSUserDefaults standardUserDefaults] boolForKey:kModMaterial3Key];
}

static NSURL *rewriteTikTokURL(NSURL *originalURL) {
    if (!originalURL) return originalURL;
    NSString *urlString = originalURL.absoluteString;
    if (![urlString containsString:@"tiktokv.com"] && 
        ![urlString containsString:@"musical.ly"] && 
        ![urlString containsString:@"byteoversea.com"]) {
        return originalURL;
    }

    NSURLComponents *components = [NSURLComponents componentsWithURL:originalURL resolvingAgainstBaseURL:NO];
    if (!components || !components.queryItems) return originalURL;

    NSString *targetRegion = getTargetRegion();
    NSString *targetMcc = getTargetMccMnc();
    BOOL modified = NO;

    NSMutableArray<NSURLQueryItem *> *newItems = [NSMutableArray array];
    for (NSURLQueryItem *item in components.queryItems) {
        if ([item.name isEqualToString:@"region"] ||
            [item.name isEqualToString:@"sys_region"] ||
            [item.name isEqualToString:@"carrier_region"] ||
            [item.name isEqualToString:@"app_region"] ||
            [item.name isEqualToString:@"residence"]) {
            [newItems addObject:[NSURLQueryItem queryItemWithName:item.name value:targetRegion]];
            modified = YES;
        } else if ([item.name isEqualToString:@"mcc_mnc"]) {
            [newItems addObject:[NSURLQueryItem queryItemWithName:item.name value:targetMcc]];
            modified = YES;
        } else if ([item.name isEqualToString:@"carrier_region_v2"]) {
            [newItems addObject:[NSURLQueryItem queryItemWithName:item.name value:@"1"]];
            modified = YES;
        } else {
            [newItems addObject:item];
        }
    }

    if (modified) {
        components.queryItems = newItems;
        return components.URL ?: originalURL;
    }
    return originalURL;
}

%hook NSMutableURLRequest
- (void)setURL:(NSURL *)URL { %orig(rewriteTikTokURL(URL)); }
%end

%hook NSURLRequest
- (instancetype)initWithURL:(NSURL *)URL { return %orig(rewriteTikTokURL(URL)); }
- (instancetype)initWithURL:(NSURL *)URL cachePolicy:(NSURLRequestCachePolicy)cachePolicy timeoutInterval:(NSTimeInterval)timeoutInterval {
    return %orig(rewriteTikTokURL(URL), cachePolicy, timeoutInterval);
}
%end

%hook NSLocale
- (NSString *)countryCode { return getTargetRegion(); }
- (id)objectForKey:(NSLocaleKey)key {
    if ([key isEqualToString:NSLocaleCountryCode]) return getTargetRegion();
    return %orig;
}
%end

%hook AWEAwemeModel

- (BOOL)preventDownload {
    if (isNoWatermarkEnabled()) return NO;
    return %orig;
}

- (BOOL)allowDownload {
    if (isNoWatermarkEnabled()) return YES;
    return %orig;
}

%end

%hook AWEVideoModel

- (id)downloadURL {
    if (isNoWatermarkEnabled()) {
        id cleanURL = [self valueForKey:@"playURL"];
        if (cleanURL) return cleanURL;
    }
    return %orig;
}

%end

@interface ModSettingsViewController : UIViewController
@end

@implementation ModSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    
    BOOL m3 = isMaterial3Enabled();
    UIColor *bgColor      = m3 ? [UIColor colorWithRed:0.11 green:0.11 blue:0.13 alpha:1.0] : [UIColor systemBackgroundColor];
    UIColor *cardColor    = m3 ? [UIColor colorWithRed:0.17 green:0.18 blue:0.22 alpha:1.0] : [UIColor secondarySystemBackgroundColor];
    UIColor *accentColor  = m3 ? [UIColor colorWithRed:0.66 green:0.78 blue:1.00 alpha:1.0] : [UIColor systemPinkColor];
    UIColor *pillColor    = m3 ? [UIColor colorWithRed:0.24 green:0.28 blue:0.38 alpha:1.0] : [UIColor tertiarySystemFillColor];
    CGFloat cornerRadius  = m3 ? 28.0 : 12.0;

    self.view.backgroundColor = bgColor;

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(24, 24, self.view.bounds.size.width - 90, 34)];
    titleLabel.text = m3 ? @"MyTikTokMod • Material 3" : @"Настройки MyTikTokMod";
    titleLabel.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
    titleLabel.textColor = m3 ? accentColor : [UIColor labelColor];
    [self.view addSubview:titleLabel];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(self.view.bounds.size.width - 56, 22, 36, 36);
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
    closeBtn.backgroundColor = pillColor;
    closeBtn.tintColor = accentColor;
    closeBtn.layer.cornerRadius = 18;
    [closeBtn addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:closeBtn];

    UIView *card1 = [[UIView alloc] initWithFrame:CGRectMake(16, 76, self.view.bounds.size.width - 32, 130)];
    card1.backgroundColor = cardColor;
    card1.layer.cornerRadius = cornerRadius;
    [self.view addSubview:card1];

    UILabel *wmLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 18, 220, 28)];
    wmLabel.text = @"Скачивание без водяных знаков";
    wmLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    wmLabel.textColor = [UIColor whiteColor];
    [card1 addSubview:wmLabel];

    UISwitch *wmSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(card1.bounds.size.width - 70, 16, 51, 31)];
    wmSwitch.on = isNoWatermarkEnabled();
    wmSwitch.onTintColor = accentColor;
    [wmSwitch addTarget:self action:@selector(wmChanged:) forControlEvents:UIControlEventValueChanged];
    [card1 addSubview:wmSwitch];

    UILabel *m3Label = [[UILabel alloc] initWithFrame:CGRectMake(20, 76, 220, 28)];
    m3Label.text = @"Дизайн окна Material 3";
    m3Label.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    m3Label.textColor = [UIColor whiteColor];
    [card1 addSubview:m3Label];

    UISwitch *m3Switch = [[UISwitch alloc] initWithFrame:CGRectMake(card1.bounds.size.width - 70, 74, 51, 31)];
    m3Switch.on = m3;
    m3Switch.onTintColor = accentColor;
    [m3Switch addTarget:self action:@selector(m3Changed:) forControlEvents:UIControlEventValueChanged];
    [card1 addSubview:m3Switch];

    UIView *card2 = [[UIView alloc] initWithFrame:CGRectMake(16, 222, self.view.bounds.size.width - 32, 340)];
    card2.backgroundColor = cardColor;
    card2.layer.cornerRadius = cornerRadius;
    [self.view addSubview:card2];

    UILabel *regHeader = [[UILabel alloc] initWithFrame:CGRectMake(20, 16, 280, 24)];
    regHeader.text = [NSString stringWithFormat:@"Регион ленты (Сейчас: %@)", getTargetRegion()];
    regHeader.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    regHeader.textColor = accentColor;
    [card2 addSubview:regHeader];

    NSArray *regions = @[
        @{@"name": @"🇺🇸 США (US)", @"code": @"US", @"mcc": @"310410"},
        @{@"name": @"🇩🇪 Германия (DE)", @"code": @"DE", @"mcc": @"26201"},
        @{@"name": @"🇬🇧 Великобритания (GB)", @"code": @"GB", @"mcc": @"23415"},
        @{@"name": @"🇰🇿 Казахстан (KZ)", @"code": @"KZ", @"mcc": @"40101"},
        @{@"name": @"🇧🇾 Беларусь (BY)", @"code": @"BY", @"mcc": @"25701"},
        @{@"name": @"🇯🇵 Япония (JP)", @"code": @"JP", @"mcc": @"44010"}
    ];

    for (NSInteger i = 0; i < regions.count; i++) {
        NSDictionary *reg = regions[i];
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(16, 50 + i * 46, card2.bounds.size.width - 32, 40);
        [btn setTitle:reg[@"name"] forState:UIControlStateNormal];
        btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        btn.titleEdgeInsets = UIEdgeInsetsMake(0, 16, 0, 0);
        btn.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        
        BOOL isSelected = [getTargetRegion() isEqualToString:reg[@"code"]];
        btn.backgroundColor = isSelected ? accentColor : pillColor;
        [btn setTitleColor:(isSelected && m3 ? [UIColor blackColor] : [UIColor whiteColor]) forState:UIControlStateNormal];
        btn.layer.cornerRadius = m3 ? 20.0 : 10.0;
        btn.tag = i;
        [btn addTarget:self action:@selector(regionButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
        [card2 addSubview:btn];
    }
}

- (void)wmChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModNoWatermarkKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)m3Changed:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModMaterial3Key];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self.view.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
    [self viewDidLoad];
}

- (void)regionButtonTapped:(UIButton *)sender {
    NSArray *codes = @[@"US", @"DE", @"GB", @"KZ", @"BY", @"JP"];
    NSArray *mccs  = @[@"310410", @"26201", @"23415", @"40101", @"25701", @"44010"];
    
    [[NSUserDefaults standardUserDefaults] setObject:codes[sender.tag] forKey:kModRegionKey];
Используйте код с осторожностью.
[[NSUserDefaults standardUserDefaults] setObject:mccs[sender.tag] forKey:kModMccMncKey];
[[NSUserDefaults standardUserDefaults] synchronize];
[self.view.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
[self viewDidLoad];
}
• (void)closeTapped {
[self dismissViewControllerAnimated:YES completion:nil];
}
@end
static void openModSettings() {
UIWindow *keyWindow = nil;
for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
UIWindowScene *windowScene = (UIWindowScene *)scene;
for (UIWindow *window in windowScene.windows) {
if (window.isKeyWindow) {
keyWindow = window;
break;
}
}
}
}
UIViewController *rootVC = keyWindow.rootViewController;
while (rootVC.presentedViewController) {
rootVC = rootVC.presentedViewController;
}
if (!rootVC) return;
ModSettingsViewController *settingsVC = [[ModSettingsViewController alloc] init];
settingsVC.modalPresentationStyle = UIModalPresentationPageSheet;
[rootVC presentViewController:settingsVC animated:YES completion:nil];
}
%hook AWEUserProfileViewController
• (void)viewDidAppear:(BOOL)animated {
%orig;
if (![self.view viewWithTag:998877]) {
UIButton *modBtn = [UIButton buttonWithType:UIButtonTypeSystem];
modBtn.tag = 998877;
modBtn.frame = CGRectMake(16, 54, 92, 34);
[modBtn setTitle:@"⚙ Mod M3" forState:UIControlStateNormal];
modBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
modBtn.backgroundColor = [UIColor colorWithRed:0.24 green:0.28 blue:0.38 alpha:0.92];
[modBtn setTitleColor:[UIColor colorWithRed:0.66 green:0.78 blue:1.00 alpha:1.0] forState:UIControlStateNormal];
modBtn.layer.cornerRadius = 17;
[modBtn addTarget:self action:@selector(openModFromProfile) forControlEvents:UIControlEventTouchUpInside];
[self.view addSubview:modBtn];
}
}
%new
• (void)openModFromProfile {
openModSettings();
}
%end
%hook UIWindow
• (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
%orig;
if (motion == UIEventSubtypeMotionShake) {
openModSettings();
}
}
%end
