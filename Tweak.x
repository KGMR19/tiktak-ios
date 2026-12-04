%config(generator=internal)
#import <UIKit/UIKit.h>
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <os/lock.h>

@interface AWEAwemeModel : NSObject
@end

@interface AWEVideoModel : NSObject
- (id)playURL;
@end

@interface AWEUserProfileViewController : UIViewController
- (void)openModFromProfile;
@end

static NSString * const kModRegionKey      = @"MyTikTokMod_Region";
static NSString * const kModMccMncKey      = @"MyTikTokMod_MccMnc";
static NSString * const kModNoWatermarkKey = @"MyTikTokMod_NoWatermark";
static NSString * const kModMaterial3Key   = @"MyTikTokMod_Material3";

static os_unfair_lock gSettingsLock = OS_UNFAIR_LOCK_INIT;
static NSString *gTargetRegion = @"US";
static NSString *gTargetMccMnc = @"310410";
static BOOL gNoWatermark = YES;
static BOOL gMaterial3 = YES;

static void refreshSettingsCache(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *region = [defaults stringForKey:kModRegionKey] ?: @"US";
    NSString *mcc    = [defaults stringForKey:kModMccMncKey] ?: @"310410";
    BOOL noWM        = ([defaults objectForKey:kModNoWatermarkKey] == nil) ? YES : [defaults boolForKey:kModNoWatermarkKey];
    BOOL m3          = ([defaults objectForKey:kModMaterial3Key] == nil) ? YES : [defaults boolForKey:kModMaterial3Key];

    os_unfair_lock_lock(&gSettingsLock);
    gTargetRegion = [region copy];
    gTargetMccMnc = [mcc copy];
    gNoWatermark  = noWM;
    gMaterial3    = m3;
    os_unfair_lock_unlock(&gSettingsLock);
}

static NSString *getTargetRegion(void) {
    os_unfair_lock_lock(&gSettingsLock);
    NSString *val = gTargetRegion;
    os_unfair_lock_unlock(&gSettingsLock);
    return val ?: @"US";
}

static NSString *getTargetMccMnc(void) {
    os_unfair_lock_lock(&gSettingsLock);
    NSString *val = gTargetMccMnc;
    os_unfair_lock_unlock(&gSettingsLock);
    return val ?: @"310410";
}

static BOOL isNoWatermarkEnabled(void) {
    os_unfair_lock_lock(&gSettingsLock);
    BOOL val = gNoWatermark;
    os_unfair_lock_unlock(&gSettingsLock);
    return val;
}

static BOOL isMaterial3Enabled(void) {
    os_unfair_lock_lock(&gSettingsLock);
    BOOL val = gMaterial3;
    os_unfair_lock_unlock(&gSettingsLock);
    return val;
}

static NSURL *rewriteTikTokURL(NSURL *originalURL) {
    if (!originalURL || originalURL.query.length == 0) return originalURL;

    NSString *host = originalURL.host;
    if (!host) return originalURL;
    if (![host containsString:@"tiktokv.com"] &&
        ![host containsString:@"musical.ly"] &&
        ![host containsString:@"byteoversea.com"]) {
        return originalURL;
    }

    NSURLComponents *components = [NSURLComponents componentsWithURL:originalURL resolvingAgainstBaseURL:NO];
    NSArray<NSURLQueryItem *> *queryItems = components.queryItems;
    if (!queryItems || queryItems.count == 0) return originalURL;

    NSString *targetRegion = getTargetRegion();
    NSString *targetMcc    = getTargetMccMnc();
    BOOL modified = NO;

    NSMutableArray<NSURLQueryItem *> *newItems = [NSMutableArray arrayWithCapacity:queryItems.count];
    for (NSURLQueryItem *item in queryItems) {
        NSString *name = item.name;
        if ([name isEqualToString:@"region"] ||
            [name isEqualToString:@"sys_region"] ||
            [name isEqualToString:@"carrier_region"] ||
            [name isEqualToString:@"app_region"] ||
            [name isEqualToString:@"residence"]) {
            [newItems addObject:[NSURLQueryItem queryItemWithName:name value:targetRegion]];
            modified = YES;
        } else if ([name isEqualToString:@"mcc_mnc"]) {
            [newItems addObject:[NSURLQueryItem queryItemWithName:name value:targetMcc]];
            modified = YES;
        } else if ([name isEqualToString:@"carrier_region_v2"]) {
            [newItems addObject:[NSURLQueryItem queryItemWithName:name value:@"1"]];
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
- (void)setURL:(NSURL *)URL {
    %orig(rewriteTikTokURL(URL));
}
%end

%hook NSURLRequest
- (instancetype)initWithURL:(NSURL *)URL {
    return %orig(rewriteTikTokURL(URL));
}
- (instancetype)initWithURL:(NSURL *)URL cachePolicy:(NSURLRequestCachePolicy)cachePolicy timeoutInterval:(NSTimeInterval)timeoutInterval {
    return %orig(rewriteTikTokURL(URL), cachePolicy, timeoutInterval);
}
%end

%hook NSLocale
- (NSString *)countryCode {
    return getTargetRegion();
}
- (id)objectForKey:(NSLocaleKey)key {
    if ([NSLocaleCountryCode isEqual:key]) {
        return getTargetRegion();
    }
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
        @try {
            if ([self respondsToSelector:@selector(playURL)]) {
                id cleanURL = [self playURL];
                if (cleanURL) return cleanURL;
            } else {
                id cleanURL = [self valueForKey:@"playURL"];
                if (cleanURL) return cleanURL;
            }
        } @catch (NSException *exception) {
            // Игнорируем, если в новой версии TikTok свойство переименовали
        }
    }
    return %orig;
}
%end

@interface ModSettingsViewController : UIViewController
@property (nonatomic, strong) UIScrollView *scrollView;
@end

@implementation ModSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self rebuildUI];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (self.scrollView && !CGRectEqualToRect(self.scrollView.frame, self.view.bounds)) {
        [self rebuildUI];
    }
}

- (void)rebuildUI {
    [self.view.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];

    BOOL m3 = isMaterial3Enabled();
    UIColor *bgColor     = m3 ? [UIColor colorWithRed:0.11 green:0.11 blue:0.13 alpha:1.0] : [UIColor systemBackgroundColor];
    UIColor *cardColor   = m3 ? [UIColor colorWithRed:0.17 green:0.18 blue:0.22 alpha:1.0] : [UIColor secondarySystemBackgroundColor];
    UIColor *accentColor = m3 ? [UIColor colorWithRed:0.66 green:0.78 blue:1.00 alpha:1.0] : [UIColor systemPinkColor];
    UIColor *pillColor   = m3 ? [UIColor colorWithRed:0.24 green:0.28 blue:0.38 alpha:1.0] : [UIColor tertiarySystemFillColor];
    UIColor *textColor   = m3 ? [UIColor whiteColor] : [UIColor labelColor];
    CGFloat cornerRadius = m3 ? 28.0 : 12.0;

    self.view.backgroundColor = bgColor;

    CGFloat width = self.view.bounds.size.width;
    if (width <= 0) width = UIScreen.mainScreen.bounds.size.width;

    self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.scrollView];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(24, 24, width - 90, 34)];
    titleLabel.text = m3 ? @"MyTikTokMod • Material 3" : @"Настройки MyTikTokMod";
    titleLabel.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
    titleLabel.textColor = m3 ? accentColor : [UIColor labelColor];
    [self.scrollView addSubview:titleLabel];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(width - 56, 22, 36, 36);
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
    closeBtn.backgroundColor = pillColor;
    closeBtn.tintColor = accentColor;
    closeBtn.layer.cornerRadius = 18;
    [closeBtn addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.scrollView addSubview:closeBtn];

    UIView *card1 = [[UIView alloc] initWithFrame:CGRectMake(16, 76, width - 32, 130)];
    card1.backgroundColor = cardColor;
    card1.layer.cornerRadius = cornerRadius;
    [self.scrollView addSubview:card1];

    UILabel *wmLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 18, card1.bounds.size.width - 100, 28)];
    wmLabel.text = @"Скачивание без водяных знаков";
    wmLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    wmLabel.textColor = textColor;
    wmLabel.adjustsFontSizeToFitWidth = YES;
    [card1 addSubview:wmLabel];

    UISwitch *wmSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(card1.bounds.size.width - 70, 16, 51, 31)];
    wmSwitch.on = isNoWatermarkEnabled();
    wmSwitch.onTintColor = accentColor;
    [wmSwitch addTarget:self action:@selector(wmChanged:) forControlEvents:UIControlEventValueChanged];
    [card1 addSubview:wmSwitch];

    UILabel *m3Label = [[UILabel alloc] initWithFrame:CGRectMake(20, 76, card1.bounds.size.width - 100, 28)];
    m3Label.text = @"Дизайн окна Material 3";
    m3Label.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    m3Label.textColor = textColor;
    m3Label.adjustsFontSizeToFitWidth = YES;
    [card1 addSubview:m3Label];

    UISwitch *m3Switch = [[UISwitch alloc] initWithFrame:CGRectMake(card1.bounds.size.width - 70, 74, 51, 31)];
    m3Switch.on = m3;
    m3Switch.onTintColor = accentColor;
    [m3Switch addTarget:self action:@selector(m3Changed:) forControlEvents:UIControlEventValueChanged];
    [card1 addSubview:m3Switch];

    NSArray *regions = @[
        @{@"name": @"🇺🇸 США (US)",            @"code": @"US", @"mcc": @"310410"},
        @{@"name": @"🇩🇪 Германия (DE)",       @"code": @"DE", @"mcc": @"26201"},
        @{@"name": @"🇬🇧 Великобритания (GB)", @"code": @"GB", @"mcc": @"23415"},
        @{@"name": @"🇰🇿 Казахстан (KZ)",      @"code": @"KZ", @"mcc": @"40101"},
        @{@"name": @"🇧🇾 Беларусь (BY)",       @"code": @"BY", @"mcc": @"25701"},
        @{@"name": @"🇯🇵 Япония (JP)",         @"code": @"JP", @"mcc": @"44010"}
    ];

    CGFloat card2Height = 64.0 + regions.count * 46.0;
    UIView *card2 = [[UIView alloc] initWithFrame:CGRectMake(16, 222, width - 32, card2Height)];
    card2.backgroundColor = cardColor;
    card2.layer.cornerRadius = cornerRadius;
    [self.scrollView addSubview:card2];

    NSString *currentRegion = getTargetRegion();
    UILabel *regHeader = [[UILabel alloc] initWithFrame:CGRectMake(20, 16, card2.bounds.size.width - 40, 24)];
    regHeader.text = [NSString stringWithFormat:@"Регион ленты (Сейчас: %@)", currentRegion];
    regHeader.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    regHeader.textColor = accentColor;
    [card2 addSubview:regHeader];

    for (NSInteger i = 0; i < (NSInteger)regions.count; i++) {
        NSDictionary *reg = regions[i];
        BOOL isSelected = [currentRegion isEqualToString:reg[@"code"]];
        UIColor *btnTextColor = isSelected ? (m3 ? [UIColor blackColor] : [UIColor whiteColor]) : textColor;

        UIButtonConfiguration *config = [UIButtonConfiguration plainButtonConfiguration];
        config.attributedTitle = [[NSAttributedString alloc] initWithString:reg[@"name"]
                                                                 attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightMedium],
            NSForegroundColorAttributeName: btnTextColor
        }];
        config.contentInsets = NSDirectionalEdgeInsetsMake(0, 16, 0, 16);
        config.background.backgroundColor = isSelected ? accentColor : pillColor;
        config.background.cornerRadius = m3 ? 20.0 : 10.0;

        UIButton *btn = [UIButton buttonWithConfiguration:config primaryAction:nil];
        btn.frame = CGRectMake(16, 50 + i * 46, card2.bounds.size.width - 32, 40);
        btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        btn.tag = i;
        [btn addTarget:self action:@selector(regionButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
        [card2 addSubview:btn];
    }

    self.scrollView.contentSize = CGSizeMake(width, CGRectGetMaxY(card2.frame) + 32);
}

- (void)wmChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModNoWatermarkKey];
    refreshSettingsCache();
}

- (void)m3Changed:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModMaterial3Key];
    refreshSettingsCache();
    [self rebuildUI];
}

- (void)regionButtonTapped:(UIButton *)sender {
    NSArray *codes = @[@"US", @"DE", @"GB", @"KZ", @"BY", @"JP"];
    NSArray *mccs  = @[@"310410", @"26201", @"23415", @"40101", @"25701", @"44010"];
    if (sender.tag < 0 || sender.tag >= (NSInteger)codes.count) return;

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:codes[sender.tag] forKey:kModRegionKey];
    [defaults setObject:mccs[sender.tag]  forKey:kModMccMncKey];
    refreshSettingsCache();
    [self rebuildUI];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

static void openModSettings(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *keyWindow = nil;
        UIWindow *fallbackWindow = nil;

        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive &&
                [scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *windowScene = (UIWindowScene *)scene;
                for (UIWindow *window in windowScene.windows) {
                    if (window.isKeyWindow) {
                        keyWindow = window;
                        break;
                    }
                    if (!fallbackWindow && window.windowLevel == UIWindowLevelNormal && !window.hidden) {
                        fallbackWindow = window;
                    }
                }
            }
            if (keyWindow) break;
        }

        UIWindow *targetWindow = keyWindow ?: fallbackWindow;
        UIViewController *topVC = targetWindow.rootViewController;
        while (topVC.presentedViewController) {
            topVC = topVC.presentedViewController;
        }
        if (!topVC || [topVC isKindOfClass:[ModSettingsViewController class]]) return;

        ModSettingsViewController *settingsVC = [[ModSettingsViewController alloc] init];
        settingsVC.modalPresentationStyle = UIModalPresentationPageSheet;
        [topVC presentViewController:settingsVC animated:YES completion:nil];
    });
}

%hook AWEUserProfileViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    UIButton *modBtn = (UIButton *)[self.view viewWithTag:998877];
    if (!modBtn) {
        modBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        modBtn.tag = 998877;
        [modBtn setTitle:@"⚙ Mod M3" forState:UIControlStateNormal];
        modBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
        modBtn.backgroundColor = [UIColor colorWithRed:0.24 green:0.28 blue:0.38 alpha:0.92];
        [modBtn setTitleColor:[UIColor colorWithRed:0.66 green:0.78 blue:1.00 alpha:1.0] forState:UIControlStateNormal];
        modBtn.layer.cornerRadius = 17;
        [modBtn addTarget:self action:@selector(openModFromProfile) forControlEvents:UIControlEventTouchUpInside];
        [self.view addSubview:modBtn];
    }
    CGFloat topOffset = self.view.safeAreaInsets.top > 0 ? self.view.safeAreaInsets.top + 8 : 54;
    modBtn.frame = CGRectMake(16, topOffset, 92, 34);
    [self.view bringSubviewToFront:modBtn];
}

- (void)viewDidLayoutSubviews {
    %orig;
    UIView *modBtn = [self.view viewWithTag:998877];
    if (modBtn) {
        CGFloat topOffset = self.view.safeAreaInsets.top > 0 ? self.view.safeAreaInsets.top + 8 : 54;
        modBtn.frame = CGRectMake(16, topOffset, 92, 34);
        [self.view bringSubviewToFront:modBtn];
    }
}

%new
- (void)openModFromProfile {
    openModSettings();
}

%end

%hook UIWindow
- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    %orig;
    if (motion == UIEventSubtypeMotionShake) {
        openModSettings();
    }
}
%end

%ctor {
    refreshSettingsCache();
}
