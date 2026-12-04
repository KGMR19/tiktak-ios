%config(generator=internal)

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <os/lock.h>
#import <objc/runtime.h>
#include <string.h>

@interface AWEAwemeModel : NSObject
@end

@interface AWEVideoModel : NSObject
- (id)playURL;
@end

static NSString * const kModRegionKey       = @"TikTak_Region";
static NSString * const kModMccMncKey       = @"TikTak_MccMnc";
static NSString * const kModNoWatermarkKey  = @"TikTak_NoWatermark";
static NSString * const kModRegionSpoofKey  = @"TikTak_RegionSpoof";
static NSString * const kModGlobalM3GrayKey = @"TikTak_GlobalM3Gray";

static os_unfair_lock gSettingsLock = OS_UNFAIR_LOCK_INIT;
static NSString *gTargetRegion = @"US";
static NSString *gTargetMccMnc = @"310410";
static BOOL gNoWatermark  = YES;
static BOOL gRegionSpoof  = NO;
static BOOL gGlobalM3Gray = YES;

static void openModSettings(void);

static void refreshSettingsCache(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *region = [defaults stringForKey:kModRegionKey] ?: @"US";
    NSString *mcc    = [defaults stringForKey:kModMccMncKey] ?: @"310410";
    BOOL noWM        = ([defaults objectForKey:kModNoWatermarkKey]  == nil) ? YES : [defaults boolForKey:kModNoWatermarkKey];
    BOOL spoof       = ([defaults objectForKey:kModRegionSpoofKey]  == nil) ? NO  : [defaults boolForKey:kModRegionSpoofKey];
    BOOL m3Gray      = ([defaults objectForKey:kModGlobalM3GrayKey] == nil) ? YES : [defaults boolForKey:kModGlobalM3GrayKey];

    os_unfair_lock_lock(&gSettingsLock);
    gTargetRegion = [region copy];
    gTargetMccMnc = [mcc copy];
    gNoWatermark  = noWM;
    gRegionSpoof  = spoof;
    gGlobalM3Gray = m3Gray;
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

static BOOL isRegionSpoofEnabled(void) {
    os_unfair_lock_lock(&gSettingsLock);
    BOOL val = gRegionSpoof;
    os_unfair_lock_unlock(&gSettingsLock);
    return val;
}

static BOOL isGlobalM3GrayEnabled(void) {
    os_unfair_lock_lock(&gSettingsLock);
    BOOL val = gGlobalM3Gray;
    os_unfair_lock_unlock(&gSettingsLock);
    return val;
}

// --- Палитра Material 3 Gray ---

static UIColor *m3BgColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.12 green:0.122 blue:0.135 alpha:1.0]; }); // #1E1F22
    return c;
}

static UIColor *m3SurfaceColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.17 green:0.176 blue:0.192 alpha:1.0]; }); // #2B2D31
    return c;
}

static UIColor *m3PillColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.22 green:0.227 blue:0.251 alpha:1.0]; }); // #383A40
    return c;
}

static UIColor *m3AccentColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.83 green:0.839 blue:0.863 alpha:1.0]; }); // #D4D6DC
    return c;
}

static UIColor *m3SwitchOnColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.48 green:0.50 blue:0.54 alpha:1.0]; }); // #7A7F8A
    return c;
}

static UIColor *m3MutedColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.58 green:0.588 blue:0.620 alpha:1.0]; }); // #94969E
    return c;
}

static UIColor *m3TextColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.94 green:0.945 blue:0.960 alpha:1.0]; }); // #F0F1F5
    return c;
}

static BOOL isOpaqueDarkColor(UIColor *color) {
    if (!color) return NO;
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if ([color getRed:&r green:&g blue:&b alpha:&a]) {
        return (a >= 0.95 && r < 0.105 && g < 0.105 && b < 0.15);
    }
    CGFloat w = 0;
    if ([color getWhite:&w alpha:&a]) {
        return (a >= 0.95 && w < 0.105);
    }
    return NO;
}

static BOOL isOpaqueLightColor(UIColor *color) {
    if (!color) return NO;
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if ([color getRed:&r green:&g blue:&b alpha:&a]) {
        return (a >= 0.95 && r > 0.87 && g > 0.87 && b > 0.87);
    }
    CGFloat w = 0;
    if ([color getWhite:&w alpha:&a]) {
        return (a >= 0.95 && w > 0.87);
    }
    return NO;
}

static BOOL isDarkOrLightBg(UIColor *color) {
    return isOpaqueDarkColor(color) || isOpaqueLightColor(color);
}

static BOOL isExcludedClass(const char *clsName) {
    if (!clsName) return YES;
    return (strstr(clsName, "Play") != NULL ||
            strstr(clsName, "Video") != NULL ||
            strstr(clsName, "Camera") != NULL ||
            strstr(clsName, "Record") != NULL ||
            strstr(clsName, "Studio") != NULL ||
            strstr(clsName, "Live") != NULL ||
            strstr(clsName, "Media") != NULL ||
            strstr(clsName, "Mask") != NULL ||
            strstr(clsName, "Gradient") != NULL ||
            strstr(clsName, "Metal") != NULL ||
            strstr(clsName, "Render") != NULL ||
            strstr(clsName, "Feed") != NULL ||
            strstr(clsName, "Captcha") != NULL ||
            strstr(clsName, "WebView") != NULL);
}

// --- Подмена региона ---

static NSURL *rewriteTikTokURL(NSURL *originalURL) {
    if (!isRegionSpoofEnabled() || !originalURL || originalURL.query.length == 0) return originalURL;

    NSString *host = originalURL.host;
    if (!host) return originalURL;
    if (![host containsString:@"tiktokv.com"] &&
        ![host containsString:@"musical.ly"] &&
        ![host containsString:@"byteoversea.com"]) {
        return originalURL;
    }

    NSString *path = originalURL.path ?: @"";
    if ([path containsString:@"/passport/"] ||
        [path containsString:@"/login"] ||
        [path containsString:@"/register"] ||
        [path containsString:@"/account"] ||
        [path containsString:@"/oauth"] ||
        [path containsString:@"/captcha"] ||
        [path containsString:@"/verify"] ||
        [path containsString:@"/device_register"]) {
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
    if (!isRegionSpoofEnabled()) return %orig;
    return getTargetRegion();
}
- (id)objectForKey:(NSLocaleKey)key {
    if (isRegionSpoofEnabled() && [NSLocaleCountryCode isEqual:key]) {
        return getTargetRegion();
    }
    return %orig;
}
%end

// --- Разблокировка скачивания ---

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
        }
    }
    return %orig;
}
%end

// --- Плавающая кнопка TikTak ---

@interface TikTakFloatingButton : UIButton
+ (instancetype)sharedButton;
@end

@implementation TikTakFloatingButton

+ (instancetype)sharedButton {
    static TikTakFloatingButton *btn = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        btn = [TikTakFloatingButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(16, 110, 88, 34);
        [btn setTitle:@"⚙ TikTak" forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
        btn.backgroundColor = [m3PillColor() colorWithAlphaComponent:0.92];
        [btn setTitleColor:m3AccentColor() forState:UIControlStateNormal];
        btn.layer.cornerRadius = 17;
        btn.layer.borderWidth = 1.0;
        btn.layer.borderColor = [m3MutedColor() colorWithAlphaComponent:0.35].CGColor;
        btn.layer.zPosition = 9999;

        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        if ([defaults objectForKey:@"TikTak_BtnX"] && [defaults objectForKey:@"TikTak_BtnY"]) {
            CGFloat x = [defaults doubleForKey:@"TikTak_BtnX"];
            CGFloat y = [defaults doubleForKey:@"TikTak_BtnY"];
            btn.center = CGPointMake(x, y);
        }

        [btn addTarget:btn action:@selector(buttonTapped) forControlEvents:UIControlEventTouchUpInside];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:btn action:@selector(handlePan:)];
        [btn addGestureRecognizer:pan];
    });
    return btn;
}

- (void)buttonTapped {
    openModSettings();
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    UIView *superview = self.superview;
    if (!superview) return;

    CGPoint translation = [pan translationInView:superview];
    CGPoint newCenter = CGPointMake(self.center.x + translation.x, self.center.y + translation.y);

    UIEdgeInsets insets = superview.safeAreaInsets;
    CGFloat halfW = self.bounds.size.width / 2.0;
    CGFloat halfH = self.bounds.size.height / 2.0;

    CGFloat minX = insets.left + halfW + 8.0;
    CGFloat maxX = superview.bounds.size.width - insets.right - halfW - 8.0;
    CGFloat minY = insets.top + halfH + 8.0;
    CGFloat maxY = superview.bounds.size.height - insets.bottom - halfH - 8.0;

    if (maxX > minX) newCenter.x = MAX(minX, MIN(maxX, newCenter.x));
    if (maxY > minY) newCenter.y = MAX(minY, MIN(maxY, newCenter.y));

    self.center = newCenter;
    [pan setTranslation:CGPointZero inView:superview];

    if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setDouble:self.center.x forKey:@"TikTak_BtnX"];
        [defaults setDouble:self.center.y forKey:@"TikTak_BtnY"];
    }
}

@end

static void attachFloatingButtonToWindow(UIWindow *window) {
    if (!window || window.windowLevel != UIWindowLevelNormal || !window.rootViewController) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        TikTakFloatingButton *btn = [TikTakFloatingButton sharedButton];
        if (btn.superview != window) {
            [window addSubview:btn];
        }
        UIEdgeInsets insets = window.safeAreaInsets;
        CGFloat halfW = btn.bounds.size.width / 2.0;
        CGFloat halfH = btn.bounds.size.height / 2.0;
        CGFloat minX = insets.left + halfW + 8.0;
        CGFloat maxX = window.bounds.size.width - insets.right - halfW - 8.0;
        CGFloat minY = insets.top + halfH + 8.0;
        CGFloat maxY = window.bounds.size.height - insets.bottom - halfH - 8.0;
        CGPoint c = btn.center;
        if (maxX > minX) c.x = MAX(minX, MIN(maxX, c.x));
        if (maxY > minY) c.y = MAX(minY, MIN(maxY, c.y));
        btn.center = c;
        [window bringSubviewToFront:btn];
    });
}

// --- Глобальная тема Material 3 Gray (для тёмного и светлого TikTok) ---

%hook UIColor
+ (UIColor *)systemBackgroundColor {
    if (isGlobalM3GrayEnabled()) return m3BgColor();
    return %orig;
}
+ (UIColor *)secondarySystemBackgroundColor {
    if (isGlobalM3GrayEnabled()) return m3SurfaceColor();
    return %orig;
}
+ (UIColor *)tertiarySystemBackgroundColor {
    if (isGlobalM3GrayEnabled()) return m3PillColor();
    return %orig;
}
+ (UIColor *)systemGroupedBackgroundColor {
    if (isGlobalM3GrayEnabled()) return m3BgColor();
    return %orig;
}
+ (UIColor *)secondarySystemGroupedBackgroundColor {
    if (isGlobalM3GrayEnabled()) return m3SurfaceColor();
    return %orig;
}
+ (UIColor *)tertiarySystemGroupedBackgroundColor {
    if (isGlobalM3GrayEnabled()) return m3PillColor();
    return %orig;
}
%end

%hook UIView
- (void)didMoveToWindow {
    %orig;
    if (!self.window || !isGlobalM3GrayEnabled()) return;
    if ([self isKindOfClass:[TikTakFloatingButton class]] ||
        [self isKindOfClass:[UIImageView class]] ||
        [self isKindOfClass:[UILabel class]] ||
        [self isKindOfClass:[UISwitch class]]) {
        return;
    }

    // Пропускаем тонкие линии/индикаторы (чтобы не сломать полосу прогресса видео)
    if (self.bounds.size.width <= 30.0 || self.bounds.size.height <= 24.0) return;

    const char *clsName = class_getName([self class]);
    if (!clsName || isExcludedClass(clsName)) return;

    if (!isDarkOrLightBg(self.backgroundColor)) return;

    if (strstr(clsName, "TabBar") != NULL ||
        strstr(clsName, "NavBar") != NULL ||
        strstr(clsName, "NavigationBar") != NULL) {
        self.backgroundColor = m3BgColor();
        return;
    }

    if (strstr(clsName, "Comment") != NULL || strstr(clsName, "Sheet") != NULL) {
        self.backgroundColor = m3SurfaceColor();
        if (self.bounds.size.height > 200.0) {
            self.layer.cornerRadius = 24.0;
            self.layer.masksToBounds = YES;
        }
        return;
    }

    if (strstr(clsName, "Cell") != NULL && self.bounds.size.height < 140.0) {
        self.backgroundColor = m3SurfaceColor();
        self.layer.cornerRadius = 16.0;
        self.layer.masksToBounds = YES;
        return;
    }

    if (strncmp(clsName, "AWE", 3) == 0 || strncmp(clsName, "TTK", 3) == 0) {
        CGFloat h = self.bounds.size.height;
        self.backgroundColor = (h > 40.0 && h < 130.0) ? m3SurfaceColor() : m3BgColor();
    }
}
%end

%hook UILabel
- (void)setTextColor:(UIColor *)textColor {
    if (isGlobalM3GrayEnabled() &&
        isOpaqueDarkColor(textColor) &&
        !isOpaqueLightColor(self.backgroundColor) &&
        !isOpaqueLightColor(self.superview.backgroundColor)) {
        %orig(m3TextColor());
        return;
    }
    %orig;
}
- (void)didMoveToWindow {
    %orig;
    if (!self.window || !isGlobalM3GrayEnabled()) return;
    if (isOpaqueDarkColor(self.textColor) &&
        !isOpaqueLightColor(self.backgroundColor) &&
        !isOpaqueLightColor(self.superview.backgroundColor)) {
        self.textColor = m3TextColor();
    }
}
%end

%hook UIViewController
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (!isGlobalM3GrayEnabled()) return;

    const char *clsName = class_getName([self class]);
    if (!clsName || strncmp(clsName, "UI", 2) == 0) return;
    if (isExcludedClass(clsName)) return;

    if (isDarkOrLightBg(self.view.backgroundColor)) {
        self.view.backgroundColor = m3BgColor();
    }
}
%end

%hook UITabBar
- (void)didMoveToWindow {
    %orig;
    if (isGlobalM3GrayEnabled()) {
        UITabBarAppearance *appearance = [[UITabBarAppearance alloc] init];
        [appearance configureWithOpaqueBackground];
        appearance.backgroundColor = m3BgColor();
        appearance.shadowColor = m3PillColor();
        self.standardAppearance = appearance;
        self.scrollEdgeAppearance = appearance;
        self.tintColor = m3AccentColor();
        self.unselectedItemTintColor = m3MutedColor();
    }
}
%end

%hook UINavigationBar
- (void)didMoveToWindow {
    %orig;
    if (isGlobalM3GrayEnabled()) {
        UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
        [appearance configureWithOpaqueBackground];
        appearance.backgroundColor = m3BgColor();
        appearance.shadowColor = [UIColor clearColor];
        appearance.titleTextAttributes = @{NSForegroundColorAttributeName: m3TextColor()};
        appearance.largeTitleTextAttributes = @{NSForegroundColorAttributeName: m3TextColor()};
        self.standardAppearance = appearance;
        self.scrollEdgeAppearance = appearance;
        self.tintColor = m3AccentColor();
    }
}
%end

%hook UITableView
- (void)didMoveToWindow {
    %orig;
    if (isGlobalM3GrayEnabled()) {
        if (isDarkOrLightBg(self.backgroundColor)) {
            self.backgroundColor = m3BgColor();
        }
        self.separatorColor = m3PillColor();
    }
}
%end

%hook UITableViewCell
- (void)didMoveToWindow {
    %orig;
    if (isGlobalM3GrayEnabled() && isDarkOrLightBg(self.backgroundColor)) {
        self.backgroundColor = m3SurfaceColor();
    }
}
%end

%hook UISwitch
- (void)didMoveToWindow {
    %orig;
    if (isGlobalM3GrayEnabled()) {
        self.onTintColor = m3SwitchOnColor();
    }
}
%end

%hook UIAlertController
- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (isGlobalM3GrayEnabled()) {
        self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        self.view.tintColor = m3AccentColor();
    }
}
%end

// --- Окно настроек TikTak (Material 3 Gray) ---

@interface ModSettingsViewController : UIViewController
@property (nonatomic, strong) UIScrollView *scrollView;
@end

@implementation ModSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self rebuildUI];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [TikTakFloatingButton sharedButton].hidden = YES;
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [TikTakFloatingButton sharedButton].hidden = NO;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (self.scrollView && !CGRectEqualToRect(self.scrollView.frame, self.view.bounds)) {
        [self rebuildUI];
    }
}

- (void)rebuildUI {
    [self.view.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];

    UIColor *bgColor       = m3BgColor();
    UIColor *cardColor     = m3SurfaceColor();
    UIColor *pillColor     = m3PillColor();
    UIColor *accentColor   = m3AccentColor();
    UIColor *switchOnColor = m3SwitchOnColor();
    UIColor *textColor     = m3TextColor();
    CGFloat cornerRadius   = 28.0;

    self.view.backgroundColor = bgColor;

    CGFloat width = self.view.bounds.size.width;
    if (width <= 0) width = UIScreen.mainScreen.bounds.size.width;

    self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.scrollView];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(24, 24, width - 90, 34)];
    titleLabel.text = @"TikTak • Material 3";
    titleLabel.font = [UIFont systemFontOfSize:22 weight:UIFontWeightBold];
    titleLabel.textColor = accentColor;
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

    UIView *card1 = [[UIView alloc] initWithFrame:CGRectMake(16, 76, width - 32, 188)];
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
    wmSwitch.onTintColor = switchOnColor;
    [wmSwitch addTarget:self action:@selector(wmChanged:) forControlEvents:UIControlEventValueChanged];
    [card1 addSubview:wmSwitch];

    UILabel *spoofLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 76, card1.bounds.size.width - 100, 28)];
    spoofLabel.text = @"Подмена региона (вкл. после входа)";
    spoofLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    spoofLabel.textColor = textColor;
    spoofLabel.adjustsFontSizeToFitWidth = YES;
    [card1 addSubview:spoofLabel];

    UISwitch *spoofSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(card1.bounds.size.width - 70, 74, 51, 31)];
    spoofSwitch.on = isRegionSpoofEnabled();
    spoofSwitch.onTintColor = switchOnColor;
    [spoofSwitch addTarget:self action:@selector(spoofChanged:) forControlEvents:UIControlEventValueChanged];
    [card1 addSubview:spoofSwitch];

    UILabel *m3Label = [[UILabel alloc] initWithFrame:CGRectMake(20, 134, card1.bounds.size.width - 100, 28)];
    m3Label.text = @"Material 3 Gray для всего TikTok";
    m3Label.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    m3Label.textColor = textColor;
    m3Label.adjustsFontSizeToFitWidth = YES;
    [card1 addSubview:m3Label];

    UISwitch *m3Switch = [[UISwitch alloc] initWithFrame:CGRectMake(card1.bounds.size.width - 70, 132, 51, 31)];
    m3Switch.on = isGlobalM3GrayEnabled();
    m3Switch.onTintColor = switchOnColor;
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
    UIView *card2 = [[UIView alloc] initWithFrame:CGRectMake(16, 280, width - 32, card2Height)];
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
        UIColor *btnTextColor = isSelected ? bgColor : textColor;

        UIButtonConfiguration *config = [UIButtonConfiguration plainButtonConfiguration];
        config.attributedTitle = [[NSAttributedString alloc] initWithString:reg[@"name"]
                                                                 attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightMedium],
            NSForegroundColorAttributeName: btnTextColor
        }];
        config.contentInsets = NSDirectionalEdgeInsetsMake(0, 16, 0, 16);
        config.background.backgroundColor = isSelected ? accentColor : pillColor;
        config.background.cornerRadius = 20.0;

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

- (void)spoofChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModRegionSpoofKey];
    refreshSettingsCache();
}

- (void)m3Changed:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModGlobalM3GrayKey];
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

%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    if (isGlobalM3GrayEnabled()) {
        self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    }
    attachFloatingButtonToWindow(self);
}
- (void)becomeKeyWindow {
    %orig;
    if (isGlobalM3GrayEnabled()) {
        self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    }
    attachFloatingButtonToWindow(self);
}
%end

%ctor {
    refreshSettingsCache();
}
