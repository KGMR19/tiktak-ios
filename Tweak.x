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
static NSString * const kModAdBlockKey      = @"TikTak_AdBlock";
static NSString * const kModNoDoubleTapKey  = @"TikTak_NoDoubleTap";
static NSString * const kModNoHapticsKey    = @"TikTak_NoHaptics";
static NSString * const kModRegionSpoofKey  = @"TikTak_RegionSpoof";
static NSString * const kModGlobalM3GrayKey = @"TikTak_GlobalM3Gray";
static NSString * const kModCompactBtnKey   = @"TikTak_CompactBtn";

static const NSInteger kModSettingsViewTag = 778899;

static os_unfair_lock gSettingsLock = OS_UNFAIR_LOCK_INIT;
static NSString *gTargetRegion = @"US";
static NSString *gTargetMccMnc = @"310410";
static BOOL gNoWatermark  = YES;
static BOOL gAdBlock      = YES;
static BOOL gNoDoubleTap  = NO;
static BOOL gNoHaptics    = NO;
static BOOL gRegionSpoof  = NO;
static BOOL gGlobalM3Gray = YES;
static BOOL gCompactBtn   = NO;

static void openModSettings(void);

static NSArray<NSDictionary<NSString *, NSString *> *> *allRegions(void) {
    static NSArray *list = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        list = @[
            @{@"name": @"🇺🇸 США (US)",            @"code": @"US", @"mcc": @"310410"},
            @{@"name": @"🇩🇪 Германия (DE)",       @"code": @"DE", @"mcc": @"26201"},
            @{@"name": @"🇬🇧 Великобритания (GB)", @"code": @"GB", @"mcc": @"23415"},
            @{@"name": @"🇫🇷 Франция (FR)",        @"code": @"FR", @"mcc": @"20801"},
            @{@"name": @"🇯🇵 Япония (JP)",         @"code": @"JP", @"mcc": @"44010"},
            @{@"name": @"🇰🇷 Южная Корея (KR)",    @"code": @"KR", @"mcc": @"45005"},
            @{@"name": @"🇨🇦 Канада (CA)",         @"code": @"CA", @"mcc": @"302720"},
            @{@"name": @"🇵🇱 Польша (PL)",         @"code": @"PL", @"mcc": @"26001"},
            @{@"name": @"🇹🇷 Турция (TR)",         @"code": @"TR", @"mcc": @"28601"},
            @{@"name": @"🇰🇿 Казахстан (KZ)",      @"code": @"KZ", @"mcc": @"40101"},
            @{@"name": @"🇧🇾 Беларусь (BY)",       @"code": @"BY", @"mcc": @"25701"},
            @{@"name": @"🇺🇦 Украина (UA)",        @"code": @"UA", @"mcc": @"25501"}
        ];
    });
    return list;
}

static void refreshSettingsCache(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *region = [defaults stringForKey:kModRegionKey] ?: @"US";
    NSString *mcc    = [defaults stringForKey:kModMccMncKey] ?: @"310410";
    BOOL noWM        = ([defaults objectForKey:kModNoWatermarkKey]  == nil) ? YES : [defaults boolForKey:kModNoWatermarkKey];
    BOOL adBlock     = ([defaults objectForKey:kModAdBlockKey]      == nil) ? YES : [defaults boolForKey:kModAdBlockKey];
    BOOL noDouble    = ([defaults objectForKey:kModNoDoubleTapKey]  == nil) ? NO  : [defaults boolForKey:kModNoDoubleTapKey];
    BOOL noHaptics   = ([defaults objectForKey:kModNoHapticsKey]    == nil) ? NO  : [defaults boolForKey:kModNoHapticsKey];
    BOOL spoof       = ([defaults objectForKey:kModRegionSpoofKey]  == nil) ? NO  : [defaults boolForKey:kModRegionSpoofKey];
    BOOL m3Gray      = ([defaults objectForKey:kModGlobalM3GrayKey] == nil) ? YES : [defaults boolForKey:kModGlobalM3GrayKey];
    BOOL compact     = ([defaults objectForKey:kModCompactBtnKey]   == nil) ? NO  : [defaults boolForKey:kModCompactBtnKey];

    os_unfair_lock_lock(&gSettingsLock);
    gTargetRegion = [region copy];
    gTargetMccMnc = [mcc copy];
    gNoWatermark  = noWM;
    gAdBlock      = adBlock;
    gNoDoubleTap  = noDouble;
    gNoHaptics    = noHaptics;
    gRegionSpoof  = spoof;
    gGlobalM3Gray = m3Gray;
    gCompactBtn   = compact;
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

static BOOL isAdBlockEnabled(void) {
    os_unfair_lock_lock(&gSettingsLock);
    BOOL val = gAdBlock;
    os_unfair_lock_unlock(&gSettingsLock);
    return val;
}

static BOOL isNoDoubleTapEnabled(void) {
    os_unfair_lock_lock(&gSettingsLock);
    BOOL val = gNoDoubleTap;
    os_unfair_lock_unlock(&gSettingsLock);
    return val;
}

static BOOL isNoHapticsEnabled(void) {
    os_unfair_lock_lock(&gSettingsLock);
    BOOL val = gNoHaptics;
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

static BOOL isCompactBtnEnabled(void) {
    os_unfair_lock_lock(&gSettingsLock);
    BOOL val = gCompactBtn;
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

static UIColor *m3SecondaryTextColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.68 green:0.690 blue:0.725 alpha:1.0]; }); // #ADB0B9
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

static BOOL isColorVisuallyDark(UIColor *color) {
    if (!color) return NO;
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if ([color getRed:&r green:&g blue:&b alpha:&a]) {
        return (a >= 0.85 && ((r + g + b) / 3.0) < 0.35);
    }
    CGFloat w = 0;
    if ([color getWhite:&w alpha:&a]) {
        return (a >= 0.85 && w < 0.35);
    }
    return NO;
}

static BOOL isDarkOrMutedGrayText(UIColor *color, BOOL *isPureDark) {
    if (!color) return NO;
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if ([color getRed:&r green:&g blue:&b alpha:&a]) {
        if (a < 0.45) return NO;
        CGFloat maxC = MAX(r, MAX(g, b));
        CGFloat minC = MIN(r, MIN(g, b));
        if (maxC - minC > 0.15) return NO;
        CGFloat lum = (r + g + b) / 3.0;
        if (lum < 0.25) {
            if (isPureDark) *isPureDark = YES;
            return YES;
        }
        if (lum < 0.56) {
            if (isPureDark) *isPureDark = NO;
            return YES;
        }
        return NO;
    }
    CGFloat w = 0;
    if ([color getWhite:&w alpha:&a]) {
        if (a < 0.45) return NO;
        if (w < 0.25) {
            if (isPureDark) *isPureDark = YES;
            return YES;
        }
        if (w < 0.56) {
            if (isPureDark) *isPureDark = NO;
            return YES;
        }
    }
    return NO;
}

static BOOL isInsideModSettings(UIView *view) {
    UIView *cur = view;
    for (int i = 0; i < 10 && cur != nil; i++) {
        if (cur.tag == kModSettingsViewTag) return YES;
        cur = cur.superview;
    }
    return NO;
}

// Возвращает YES только если под элементом реально подтверждён тёмный фон
static BOOL effectiveBackgroundIsDark(UIView *view) {
    UIView *cur = view;
    for (int i = 0; i < 8 && cur != nil; i++) {
        UIColor *bg = cur.backgroundColor;
        if (bg) {
            CGFloat r = 0, g = 0, b = 0, a = 0;
            CGFloat w = 0;
            BOOL got = [bg getRed:&r green:&g blue:&b alpha:&a] || [bg getWhite:&w alpha:&a];
            if (got && a >= 0.85) {
                return isColorVisuallyDark(bg);
            }
        }
        cur = cur.superview;
    }
    return NO;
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

static void refreshLabelsInsideView(UIView *root, int depth) {
    if (!root || depth > 2) return;
    for (UIView *sub in root.subviews) {
        if ([sub isKindOfClass:[UILabel class]]) {
            UILabel *lbl = (UILabel *)sub;
            BOOL pureDark = NO;
            if (isDarkOrMutedGrayText(lbl.textColor, &pureDark) && effectiveBackgroundIsDark(lbl)) {
                lbl.textColor = pureDark ? m3TextColor() : m3SecondaryTextColor();
            }
        } else if (sub.subviews.count > 0) {
            refreshLabelsInsideView(sub, depth + 1);
        }
    }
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

// --- Скачивание без водяных знаков + AdBlock ---

%hook AWEAwemeModel
- (BOOL)preventDownload {
    if (isNoWatermarkEnabled()) return NO;
    return %orig;
}
- (BOOL)allowDownload {
    if (isNoWatermarkEnabled()) return YES;
    return %orig;
}
- (BOOL)isAds {
    if (isAdBlockEnabled()) return NO;
    return %orig;
}
- (BOOL)isAd {
    if (isAdBlockEnabled()) return NO;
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

// --- Отключение вибрации (Haptics) ---

%hook UIImpactFeedbackGenerator
- (void)impactOccurred {
    if (isNoHapticsEnabled()) return;
    %orig;
}
- (void)impactOccurredWithIntensity:(CGFloat)intensity {
    if (isNoHapticsEnabled()) return;
    %orig;
}
%end

%hook UINotificationFeedbackGenerator
- (void)notificationOccurred:(UINotificationFeedbackType)notificationType {
    if (isNoHapticsEnabled()) return;
    %orig;
}
%end

%hook UISelectionFeedbackGenerator
- (void)selectionChanged {
    if (isNoHapticsEnabled()) return;
    %orig;
}
%end

// --- Плавающая кнопка TikTak ---

@interface TikTakFloatingButton : UIButton
+ (instancetype)sharedButton;
- (void)applyStyle;
@end

@implementation TikTakFloatingButton

+ (instancetype)sharedButton {
    static TikTakFloatingButton *btn = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        btn = [TikTakFloatingButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(16, 110, 88, 34);
        btn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
        btn.backgroundColor = [m3PillColor() colorWithAlphaComponent:0.92];
        [btn setTitleColor:m3AccentColor() forState:UIControlStateNormal];
        btn.layer.borderWidth = 1.0;
        btn.layer.borderColor = [m3MutedColor() colorWithAlphaComponent:0.35].CGColor;
        btn.layer.zPosition = 9999;
        [btn applyStyle];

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

- (void)applyStyle {
    CGPoint oldCenter = self.center;
    if (isCompactBtnEnabled()) {
        self.bounds = CGRectMake(0, 0, 38, 38);
        [self setTitle:@"⚙" forState:UIControlStateNormal];
        self.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
        self.layer.cornerRadius = 19;
    } else {
        self.bounds = CGRectMake(0, 0, 88, 34);
        [self setTitle:@"⚙ TikTak" forState:UIControlStateNormal];
        self.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
        self.layer.cornerRadius = 17;
    }
    if (oldCenter.x > 0 && oldCenter.y > 0) {
        self.center = oldCenter;
    }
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

// --- Глобальная тема Material 3 Gray + отключение двойного тапа ---

static UIColor *targetM3ColorForView(UIView *view, UIColor *currentColor) {
    if (!view || !isDarkOrLightBg(currentColor)) return nil;
    if ([view isKindOfClass:[TikTakFloatingButton class]] ||
        [view isKindOfClass:[UIImageView class]] ||
        [view isKindOfClass:[UILabel class]] ||
        [view isKindOfClass:[UISwitch class]] ||
        [view isKindOfClass:[UITextField class]]) {
        return nil;
    }
    if (isInsideModSettings(view)) return nil;
    if (view.bounds.size.width <= 30.0 || view.bounds.size.height <= 24.0) return nil;

    const char *clsName = class_getName([view class]);
    if (!clsName || isExcludedClass(clsName)) return nil;

    if (strstr(clsName, "TabBar") != NULL ||
        strstr(clsName, "NavBar") != NULL ||
        strstr(clsName, "NavigationBar") != NULL) {
        return m3BgColor();
    }

    if (strstr(clsName, "Comment") != NULL || strstr(clsName, "Sheet") != NULL) {
        if (view.bounds.size.height > 200.0) {
            view.layer.cornerRadius = 24.0;
            view.layer.masksToBounds = YES;
        }
        return m3SurfaceColor();
    }

    if (strstr(clsName, "Cell") != NULL && view.bounds.size.height < 140.0) {
        view.layer.cornerRadius = 16.0;
        view.layer.masksToBounds = YES;
        return m3SurfaceColor();
    }

    CGFloat h = view.bounds.size.height;
    return (h > 40.0 && h < 120.0 && view.bounds.size.width < 360.0) ? m3SurfaceColor() : m3BgColor();
}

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
- (void)setBackgroundColor:(UIColor *)backgroundColor {
    if (isGlobalM3GrayEnabled()) {
        UIColor *mapped = targetM3ColorForView(self, backgroundColor);
        if (mapped) {
            %orig(mapped);
            refreshLabelsInsideView(self, 0);
            return;
        }
    }
    %orig;
}
- (void)didMoveToWindow {
    %orig;
    if (!self.window) return;

    const char *clsName = class_getName([self class]);
    if (isNoDoubleTapEnabled() && clsName &&
        (strstr(clsName, "Interaction") != NULL || strstr(clsName, "Aweme") != NULL || strstr(clsName, "Feed") != NULL)) {
        for (UIGestureRecognizer *gr in self.gestureRecognizers) {
            if ([gr isKindOfClass:[UITapGestureRecognizer class]] &&
                ((UITapGestureRecognizer *)gr).numberOfTapsRequired == 2) {
                gr.enabled = NO;
            }
        }
    }

    if (isGlobalM3GrayEnabled()) {
        UIColor *mapped = targetM3ColorForView(self, self.backgroundColor);
        if (mapped) {
            self.backgroundColor = mapped;
            refreshLabelsInsideView(self, 0);
        }
    }
}
- (void)layoutSubviews {
    %orig;
    if (!self.window || !isGlobalM3GrayEnabled()) return;
    UIColor *mapped = targetM3ColorForView(self, self.backgroundColor);
    if (mapped) {
        self.backgroundColor = mapped;
        refreshLabelsInsideView(self, 0);
    }
}
%end

%hook UILabel
- (void)setTextColor:(UIColor *)textColor {
    BOOL pureDark = NO;
    if (isGlobalM3GrayEnabled() &&
        !isInsideModSettings(self) &&
        isDarkOrMutedGrayText(textColor, &pureDark) &&
        effectiveBackgroundIsDark(self)) {
        %orig(pureDark ? m3TextColor() : m3SecondaryTextColor());
        return;
    }
    %orig;
}
- (void)setAttributedText:(NSAttributedString *)attributedText {
    if (isGlobalM3GrayEnabled() &&
        attributedText.length > 0 &&
        !isInsideModSettings(self) &&
        effectiveBackgroundIsDark(self)) {
        NSMutableAttributedString *mutableAttr = [attributedText mutableCopy];
        [mutableAttr enumerateAttribute:NSForegroundColorAttributeName
                                inRange:NSMakeRange(0, mutableAttr.length)
                                options:0
                             usingBlock:^(id value, NSRange range, BOOL *stop) {
            UIColor *col = [value isKindOfClass:[UIColor class]] ? (UIColor *)value : nil;
            BOOL pureDark = NO;
            if (col && isDarkOrMutedGrayText(col, &pureDark)) {
                [mutableAttr addAttribute:NSForegroundColorAttributeName
                                    value:(pureDark ? m3TextColor() : m3SecondaryTextColor())
                                    range:range];
            }
        }];
        %orig(mutableAttr);
        return;
    }
    %orig;
}
- (void)didMoveToWindow {
    %orig;
    if (!self.window || !isGlobalM3GrayEnabled() || isInsideModSettings(self)) return;
    if (!effectiveBackgroundIsDark(self)) return;

    BOOL pureDark = NO;
    if (isDarkOrMutedGrayText(self.textColor, &pureDark)) {
        self.textColor = pureDark ? m3TextColor() : m3SecondaryTextColor();
    }
}
%end

%hook UITextField
- (void)didMoveToWindow {
    %orig;
    if (!self.window || !isGlobalM3GrayEnabled() || isInsideModSettings(self)) return;
    if (effectiveBackgroundIsDark(self)) {
        BOOL pureDark = NO;
        if (isDarkOrMutedGrayText(self.textColor, &pureDark)) {
            self.textColor = m3TextColor();
        }
        self.keyboardAppearance = UIKeyboardAppearanceDark;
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
        refreshLabelsInsideView(self.view, 0);
    }
}
- (void)viewDidLayoutSubviews {
    %orig;
    if (!isGlobalM3GrayEnabled()) return;

    const char *clsName = class_getName([self class]);
    if (!clsName || strncmp(clsName, "UI", 2) == 0) return;
    if (isExcludedClass(clsName)) return;

    if (isDarkOrLightBg(self.view.backgroundColor)) {
        self.view.backgroundColor = m3BgColor();
        refreshLabelsInsideView(self.view, 0);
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
        refreshLabelsInsideView(self.contentView, 0);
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

// --- Очистка кэша ---

static NSString *clearAppCache(void) {
    NSFileManager *fm = [NSFileManager defaultManager];
    unsigned long long freedBytes = 0;

    NSMutableArray<NSString *> *dirs = [NSMutableArray array];
    NSString *cachesDir = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    if (cachesDir) [dirs addObject:cachesDir];
    NSString *tmpDir = NSTemporaryDirectory();
    if (tmpDir) [dirs addObject:tmpDir];

    for (NSString *dir in dirs) {
        NSArray<NSString *> *items = [fm contentsOfDirectoryAtPath:dir error:nil];
        for (NSString *item in items) {
            NSString *fullPath = [dir stringByAppendingPathComponent:item];
            NSDictionary *attrs = [fm attributesOfItemAtPath:fullPath error:nil];
            if ([attrs.fileType isEqualToString:NSFileTypeDirectory]) {
                NSDirectoryEnumerator *en = [fm enumeratorAtPath:fullPath];
                NSString *sub = nil;
                while ((sub = [en nextObject])) {
                    NSDictionary *subAttrs = [fm attributesOfItemAtPath:[fullPath stringByAppendingPathComponent:sub] error:nil];
                    freedBytes += subAttrs.fileSize;
                }
            } else {
                freedBytes += attrs.fileSize;
            }
            [fm removeItemAtPath:fullPath error:nil];
        }
    }

    double mb = (double)freedBytes / (1024.0 * 1024.0);
    return [NSString stringWithFormat:@"Очищено %.1f МБ кэша", mb];
}

// --- Окно настроек TikTak (Material 3 Gray) ---

@interface ModSettingsViewController : UIViewController
@property (nonatomic, strong) UIScrollView *scrollView;
@end

@implementation ModSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.tag = kModSettingsViewTag;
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

- (void)addSwitchRowInCard:(UIView *)card y:(CGFloat)y title:(NSString *)title on:(BOOL)isOn action:(SEL)action {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(20, y + 2, card.bounds.size.width - 100, 28)];
    lbl.text = title;
    lbl.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    lbl.textColor = m3TextColor();
    lbl.adjustsFontSizeToFitWidth = YES;
    [card addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(card.bounds.size.width - 70, y, 51, 31)];
    sw.on = isOn;
    sw.onTintColor = m3SwitchOnColor();
    [sw addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [card addSubview:sw];
}

- (void)rebuildUI {
    [self.view.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];

    UIColor *bgColor     = m3BgColor();
    UIColor *cardColor   = m3SurfaceColor();
    UIColor *pillColor   = m3PillColor();
    UIColor *accentColor = m3AccentColor();
    UIColor *textColor   = m3TextColor();
    CGFloat cornerRadius = 28.0;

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

    UIView *card1 = [[UIView alloc] initWithFrame:CGRectMake(16, 76, width - 32, 408)];
    card1.backgroundColor = cardColor;
    card1.layer.cornerRadius = cornerRadius;
    [self.scrollView addSubview:card1];

    [self addSwitchRowInCard:card1 y:16  title:@"Скачивание без водяных знаков"      on:isNoWatermarkEnabled() action:@selector(wmChanged:)];
    [self addSwitchRowInCard:card1 y:72  title:@"Блокировка рекламы в ленте"        on:isAdBlockEnabled()     action:@selector(adChanged:)];
    [self addSwitchRowInCard:card1 y:128 title:@"Отключить лайк двойным тапом"      on:isNoDoubleTapEnabled() action:@selector(doubleTapChanged:)];
    [self addSwitchRowInCard:card1 y:184 title:@"Отключить вибрацию (Haptics)"      on:isNoHapticsEnabled()   action:@selector(hapticsChanged:)];
    [self addSwitchRowInCard:card1 y:240 title:@"Подмена региона (вкл. после входа)" on:isRegionSpoofEnabled() action:@selector(spoofChanged:)];
    [self addSwitchRowInCard:card1 y:296 title:@"Material 3 Gray для всего TikTok"  on:isGlobalM3GrayEnabled() action:@selector(m3Changed:)];
    [self addSwitchRowInCard:card1 y:352 title:@"Компактная кнопка (только ⚙)"      on:isCompactBtnEnabled()  action:@selector(compactChanged:)];

    UIButtonConfiguration *cacheConfig = [UIButtonConfiguration plainButtonConfiguration];
    cacheConfig.attributedTitle = [[NSAttributedString alloc] initWithString:@"🗑 Очистить кэш TikTok"
                                                                  attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: textColor
    }];
    cacheConfig.background.backgroundColor = pillColor;
    cacheConfig.background.cornerRadius = 24.0;
    UIButton *clearBtn = [UIButton buttonWithConfiguration:cacheConfig primaryAction:nil];
    clearBtn.frame = CGRectMake(16, 498, width - 32, 48);
    [clearBtn addTarget:self action:@selector(clearCacheTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.scrollView addSubview:clearBtn];

    NSArray<NSDictionary<NSString *, NSString *> *> *regions = allRegions();
    CGFloat card2Height = 64.0 + regions.count * 46.0;
    UIView *card2 = [[UIView alloc] initWithFrame:CGRectMake(16, 560, width - 32, card2Height)];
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

- (void)adChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModAdBlockKey];
    refreshSettingsCache();
}

- (void)doubleTapChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModNoDoubleTapKey];
    refreshSettingsCache();
}

- (void)hapticsChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModNoHapticsKey];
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

- (void)compactChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModCompactBtnKey];
    refreshSettingsCache();
    [[TikTakFloatingButton sharedButton] applyStyle];
}

- (void)clearCacheTapped {
    NSString *msg = clearAppCache();
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"TikTak"
                                                                   message:msg
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)regionButtonTapped:(UIButton *)sender {
    NSArray<NSDictionary<NSString *, NSString *> *> *regions = allRegions();
    if (sender.tag < 0 || sender.tag >= (NSInteger)regions.count) return;

    NSDictionary *reg = regions[sender.tag];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:reg[@"code"] forKey:kModRegionKey];
    [defaults setObject:reg[@"mcc"]  forKey:kModMccMncKey];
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
