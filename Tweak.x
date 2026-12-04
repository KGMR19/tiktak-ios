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
            @{@"name": @"США",            @"flag": @"🇺🇸", @"code": @"US", @"mcc": @"310410"},
            @{@"name": @"Германия",       @"flag": @"🇩🇪", @"code": @"DE", @"mcc": @"26201"},
            @{@"name": @"Британия",       @"flag": @"🇬🇧", @"code": @"GB", @"mcc": @"23415"},
            @{@"name": @"Франция",        @"flag": @"🇫🇷", @"code": @"FR", @"mcc": @"20801"},
            @{@"name": @"Япония",         @"flag": @"🇯🇵", @"code": @"JP", @"mcc": @"44010"},
            @{@"name": @"Юж. Корея",      @"flag": @"🇰🇷", @"code": @"KR", @"mcc": @"45005"},
            @{@"name": @"Канада",         @"flag": @"🇨🇦", @"code": @"CA", @"mcc": @"302720"},
            @{@"name": @"Польша",         @"flag": @"🇵🇱", @"code": @"PL", @"mcc": @"26001"},
            @{@"name": @"Турция",         @"flag": @"🇹🇷", @"code": @"TR", @"mcc": @"28601"},
            @{@"name": @"Казахстан",      @"flag": @"🇰🇿", @"code": @"KZ", @"mcc": @"40101"},
            @{@"name": @"Беларусь",       @"flag": @"🇧🇾", @"code": @"BY", @"mcc": @"25701"},
            @{@"name": @"Украина",        @"flag": @"🇺🇦", @"code": @"UA", @"mcc": @"25501"}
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

// --- Палитра Material 3 Expressive (Monochrome Gray) ---

static UIColor *m3BgColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.118 green:0.122 blue:0.135 alpha:1.0]; }); // #1E1F22
    return c;
}

static UIColor *m3SurfaceColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.165 green:0.172 blue:0.190 alpha:1.0]; }); // #2A2C30
    return c;
}

static UIColor *m3PillColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.215 green:0.224 blue:0.248 alpha:1.0]; }); // #37393F
    return c;
}

static UIColor *m3DividerColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.26 green:0.27 blue:0.30 alpha:0.65]; });
    return c;
}

static UIColor *m3AccentColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.84 green:0.85 blue:0.88 alpha:1.0]; }); // #D6D9E0
    return c;
}

static UIColor *m3SecondaryTextColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.65 green:0.665 blue:0.705 alpha:1.0]; }); // #A6AAB4
    return c;
}

static UIColor *m3SwitchOnColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.49 green:0.51 blue:0.56 alpha:1.0]; }); // #7D828F
    return c;
}

static UIColor *m3MutedColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.56 green:0.57 blue:0.61 alpha:1.0]; }); // #8F919C
    return c;
}

static UIColor *m3TextColor(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [UIColor colorWithRed:0.945 green:0.950 blue:0.965 alpha:1.0]; }); // #F1F2F6
    return c;
}

static BOOL isOpaqueDarkColor(UIColor *color) {
    if (!color) return NO;
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if ([color getRed:&r green:&g blue:&b alpha:&a]) {
        return (a >= 0.95 && r < 0.105 && g < 0.105 && b < 0.145);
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
    for (int i = 0; i < 12 && cur != nil; i++) {
        if (cur.tag == kModSettingsViewTag) return YES;
        cur = cur.superview;
    }
    return NO;
}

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

// --- Плавающая кнопка TikTak (с тенью и прилипанием к краю) ---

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
        btn.frame = CGRectMake(12, 118, 92, 36);
        btn.backgroundColor = [m3SurfaceColor() colorWithAlphaComponent:0.94];
        [btn setTitleColor:m3AccentColor() forState:UIControlStateNormal];
        btn.layer.borderWidth = 1.0;
        btn.layer.borderColor = [m3MutedColor() colorWithAlphaComponent:0.35].CGColor;
        btn.layer.shadowColor = [UIColor blackColor].CGColor;
        btn.layer.shadowOpacity = 0.35;
        btn.layer.shadowRadius = 8.0;
        btn.layer.shadowOffset = CGSizeMake(0, 4);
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
        self.bounds = CGRectMake(0, 0, 40, 40);
        [self setTitle:@"⚙" forState:UIControlStateNormal];
        self.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
        self.layer.cornerRadius = 20;
    } else {
        self.bounds = CGRectMake(0, 0, 92, 36);
        [self setTitle:@"⚙ TikTak" forState:UIControlStateNormal];
        self.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightBold];
        self.layer.cornerRadius = 18;
    }
    if (oldCenter.x > 0 && oldCenter.y > 0) {
        self.center = oldCenter;
    }
}

- (void)buttonTapped {
    [UIView animateWithDuration:0.12 animations:^{
        self.transform = CGAffineTransformMakeScale(0.92, 0.92);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.18 animations:^{
            self.transform = CGAffineTransformIdentity;
        }];
        openModSettings();
    }];
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    UIView *superview = self.superview;
    if (!superview) return;

    CGPoint translation = [pan translationInView:superview];
    CGPoint newCenter = CGPointMake(self.center.x + translation.x, self.center.y + translation.y);

    UIEdgeInsets insets = superview.safeAreaInsets;
    CGFloat halfW = self.bounds.size.width / 2.0;
    CGFloat halfH = self.bounds.size.height / 2.0;

    CGFloat minX = insets.left + halfW + 10.0;
    CGFloat maxX = superview.bounds.size.width - insets.right - halfW - 10.0;
    CGFloat minY = insets.top + halfH + 8.0;
    CGFloat maxY = superview.bounds.size.height - insets.bottom - halfH - 8.0;

    if (maxX > minX) newCenter.x = MAX(minX, MIN(maxX, newCenter.x));
    if (maxY > minY) newCenter.y = MAX(minY, MIN(maxY, newCenter.y));

    self.center = newCenter;
    [pan setTranslation:CGPointZero inView:superview];

    if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        CGFloat snapX = (self.center.x < superview.bounds.size.width / 2.0) ? minX : maxX;
        CGPoint snappedCenter = CGPointMake(snapX, self.center.y);

        [UIView animateWithDuration:0.32
                              delay:0
             usingSpringWithDamping:0.75
              initialSpringVelocity:0.4
                            options:UIViewAnimationOptionAllowUserInteraction
                         animations:^{
            self.center = snappedCenter;
        } completion:nil];

        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        [defaults setDouble:snappedCenter.x forKey:@"TikTak_BtnX"];
        [defaults setDouble:snappedCenter.y forKey:@"TikTak_BtnY"];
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
        CGFloat minX = insets.left + halfW + 10.0;
        CGFloat maxX = window.bounds.size.width - insets.right - halfW - 10.0;
        CGFloat minY = insets.top + halfH + 8.0;
        CGFloat maxY = window.bounds.size.height - insets.bottom - halfH - 8.0;
        CGPoint c = btn.center;
        if (maxX > minX) c.x = MAX(minX, MIN(maxX, c.x));
        if (maxY > minY) c.y = MAX(minY, MIN(maxY, c.y));
        btn.center = c;
        [window bringSubviewToFront:btn];
    });
}

// --- Глобальная тема Material 3 Gray ---

static UIColor *targetM3ColorForView(UIView *view, UIColor *currentColor) {
    if (!view || !currentColor) return nil;
    if ([currentColor isEqual:m3BgColor()] ||
        [currentColor isEqual:m3SurfaceColor()] ||
        [currentColor isEqual:m3PillColor()]) {
        return nil;
    }
    if (!isDarkOrLightBg(currentColor)) return nil;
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

// --- Кэш: подсчёт и очистка ---

static double calculateCacheSizeMB(void) {
    NSFileManager *fm = [NSFileManager defaultManager];
    unsigned long long totalBytes = 0;

    NSMutableArray<NSString *> *dirs = [NSMutableArray array];
    NSString *cachesDir = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    if (cachesDir) [dirs addObject:cachesDir];
    NSString *tmpDir = NSTemporaryDirectory();
    if (tmpDir) [dirs addObject:tmpDir];

    for (NSString *dir in dirs) {
        NSDirectoryEnumerator *en = [fm enumeratorAtPath:dir];
        NSString *sub = nil;
        while ((sub = [en nextObject])) {
            NSDictionary *attrs = [fm attributesOfItemAtPath:[dir stringByAppendingPathComponent:sub] error:nil];
            totalBytes += attrs.fileSize;
        }
    }
    return (double)totalBytes / (1024.0 * 1024.0);
}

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

// --- Окно настроек TikTak (Material 3 Expressive Gray) ---

@interface ModSettingsViewController : UIViewController
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UILabel *cacheSubtitleLabel;
@end

@implementation ModSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.tag = kModSettingsViewTag;
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self rebuildUI];
    [self updateCacheSizeAsync];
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
        [self updateCacheSizeAsync];
    }
}

- (void)updateCacheSizeAsync {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        double mb = calculateCacheSizeMB();
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (strongSelf && strongSelf.cacheSubtitleLabel) {
                strongSelf.cacheSubtitleLabel.text = [NSString stringWithFormat:@"Сейчас занято: %.1f МБ • Нажмите для очистки", mb];
            }
        });
    });
}

- (UILabel *)makeSectionHeader:(NSString *)title x:(CGFloat)x y:(CGFloat)y {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(x, y, 280, 18)];
    lbl.text = title;
    lbl.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightBold];
    lbl.textColor = m3MutedColor();
    return lbl;
}

- (UIView *)makeChip:(NSString *)text active:(BOOL)active x:(CGFloat)x {
    UILabel *chip = [[UILabel alloc] init];
    chip.text = text;
    chip.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
    chip.textAlignment = NSTextAlignmentCenter;
    chip.textColor = active ? m3BgColor() : m3SecondaryTextColor();
    chip.backgroundColor = active ? m3AccentColor() : m3PillColor();
    chip.layer.cornerRadius = 12.0;
    chip.layer.masksToBounds = YES;
    CGSize sz = [chip sizeThatFits:CGSizeMake(200, 24)];
    chip.frame = CGRectMake(x, 0, sz.width + 20.0, 24.0);
    return chip;
}

- (void)addM3SwitchRowInCard:(UIView *)card
                           y:(CGFloat)y
                        icon:(NSString *)symbolName
                       title:(NSString *)title
                    subtitle:(NSString *)subtitle
                          on:(BOOL)isOn
                      action:(SEL)action
                 showDivider:(BOOL)showDivider {
    CGFloat w = card.bounds.size.width;

    UIView *iconBox = [[UIView alloc] initWithFrame:CGRectMake(16, y + 12, 36, 36)];
    iconBox.backgroundColor = m3PillColor();
    iconBox.layer.cornerRadius = 11.0;
    [card addSubview:iconBox];

    UIImage *img = [UIImage systemImageNamed:symbolName];
    UIImageView *iv = [[UIImageView alloc] initWithImage:img];
    iv.tintColor = isOn ? m3AccentColor() : m3MutedColor();
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.frame = CGRectMake(8, 8, 20, 20);
    [iconBox addSubview:iv];

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(64, y + 10, w - 134, 20)];
    lbl.text = title;
    lbl.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightSemibold];
    lbl.textColor = m3TextColor();
    lbl.adjustsFontSizeToFitWidth = YES;
    [card addSubview:lbl];

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(64, y + 31, w - 134, 15)];
    sub.text = subtitle;
    sub.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightRegular];
    sub.textColor = m3SecondaryTextColor();
    sub.adjustsFontSizeToFitWidth = YES;
    [card addSubview:sub];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 66, y + 15, 51, 31)];
    sw.transform = CGAffineTransformMakeScale(0.88, 0.88);
    sw.on = isOn;
    sw.onTintColor = m3SwitchOnColor();
    [sw addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [card addSubview:sw];

    if (showDivider) {
        UIView *div = [[UIView alloc] initWithFrame:CGRectMake(64, y + 59.5, w - 80, 0.5)];
        div.backgroundColor = m3DividerColor();
        [card addSubview:div];
    }
}

- (void)rebuildUI {
    [self.view.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];

    UIColor *bgColor     = m3BgColor();
    UIColor *cardColor   = m3SurfaceColor();
    UIColor *pillColor   = m3PillColor();
    UIColor *accentColor = m3AccentColor();
    UIColor *textColor   = m3TextColor();
    CGFloat cardRadius   = 26.0;

    self.view.backgroundColor = bgColor;

    CGFloat width = self.view.bounds.size.width;
    if (width <= 0) width = UIScreen.mainScreen.bounds.size.width;

    self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.scrollView.showsVerticalScrollIndicator = NO;
    [self.view addSubview:self.scrollView];

    UIView *heroCard = [[UIView alloc] initWithFrame:CGRectMake(16, 22, width - 32, 110)];
    heroCard.backgroundColor = cardColor;
    heroCard.layer.cornerRadius = 28.0;
    heroCard.layer.borderWidth = 1.0;
    heroCard.layer.borderColor = m3DividerColor().CGColor;
    [self.scrollView addSubview:heroCard];

    UIView *logoBadge = [[UIView alloc] initWithFrame:CGRectMake(16, 16, 44, 44)];
    logoBadge.backgroundColor = pillColor;
    logoBadge.layer.cornerRadius = 15.0;
    [heroCard addSubview:logoBadge];

    UIImageView *logoIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"sparkles"]];
    logoIcon.tintColor = accentColor;
    logoIcon.contentMode = UIViewContentModeScaleAspectFit;
    logoIcon.frame = CGRectMake(10, 10, 24, 24);
    [logoBadge addSubview:logoIcon];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(72, 16, heroCard.bounds.size.width - 130, 24)];
    titleLabel.text = @"TikTak";
    titleLabel.font = [UIFont systemFontOfSize:21 weight:UIFontWeightBold];
    titleLabel.textColor = textColor;
    [heroCard addSubview:titleLabel];

    UILabel *subTitle = [[UILabel alloc] initWithFrame:CGRectMake(72, 41, heroCard.bounds.size.width - 130, 16)];
    subTitle.text = @"Material 3 Gray Edition";
    subTitle.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    subTitle.textColor = m3SecondaryTextColor();
    [heroCard addSubview:subTitle];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(heroCard.bounds.size.width - 52, 18, 34, 34);
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    closeBtn.backgroundColor = pillColor;
    closeBtn.tintColor = accentColor;
    closeBtn.layer.cornerRadius = 17;
    [closeBtn addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [heroCard addSubview:closeBtn];

    UIView *chipRow = [[UIView alloc] initWithFrame:CGRectMake(16, 72, heroCard.bounds.size.width - 32, 24)];
    [heroCard addSubview:chipRow];

    UIView *chip1 = [self makeChip:(isNoWatermarkEnabled() ? @"↓ Без знака" : @"↓ Стандарт") active:isNoWatermarkEnabled() x:0];
    UIView *chip2 = [self makeChip:(isAdBlockEnabled() ? @"✕ Без рекламы" : @"Реклама") active:isAdBlockEnabled() x:CGRectGetMaxX(chip1.frame) + 6];
    NSString *regChipText = isRegionSpoofEnabled() ? [NSString stringWithFormat:@"🌐 %@", getTargetRegion()] : @"🌐 Локальный";
    UIView *chip3 = [self makeChip:regChipText active:isRegionSpoofEnabled() x:CGRectGetMaxX(chip2.frame) + 6];
    [chipRow addSubview:chip1];
    [chipRow addSubview:chip2];
    [chipRow addSubview:chip3];

    CGFloat yCursor = CGRectGetMaxY(heroCard.frame) + 18;
    [self.scrollView addSubview:[self makeSectionHeader:@"ВИДЕО И ЛЕНТА" x:24 y:yCursor]];
    yCursor += 24;

    UIView *cardVideo = [[UIView alloc] initWithFrame:CGRectMake(16, yCursor, width - 32, 180)];
    cardVideo.backgroundColor = cardColor;
    cardVideo.layer.cornerRadius = cardRadius;
    [self.scrollView addSubview:cardVideo];

    [self addM3SwitchRowInCard:cardVideo y:0   icon:@"arrow.down.circle.fill" title:@"Скачивание без знаков"      subtitle:@"Чистое видео в оригинальном качестве" on:isNoWatermarkEnabled() action:@selector(wmChanged:)        showDivider:YES];
    [self addM3SwitchRowInCard:cardVideo y:60  icon:@"eye.slash.fill"         title:@"Блокировка рекламы"         subtitle:@"Убирает спонсорские ролики из ленты"  on:isAdBlockEnabled()     action:@selector(adChanged:)        showDivider:YES];
    [self addM3SwitchRowInCard:cardVideo y:120 icon:@"hand.tap.fill"          title:@"Без лайка двойным тапом"    subtitle:@"Защита от случайных лайков"          on:isNoDoubleTapEnabled() action:@selector(doubleTapChanged:) showDivider:NO];

    yCursor = CGRectGetMaxY(cardVideo.frame) + 18;
    [self.scrollView addSubview:[self makeSectionHeader:@"ИНТЕРФЕЙС И СИСТЕМА" x:24 y:yCursor]];
    yCursor += 24;

    UIView *cardSys = [[UIView alloc] initWithFrame:CGRectMake(16, yCursor, width - 32, 240)];
    cardSys.backgroundColor = cardColor;
    cardSys.layer.cornerRadius = cardRadius;
    [self.scrollView addSubview:cardSys];

    [self addM3SwitchRowInCard:cardSys y:0   icon:@"paintbrush.fill" title:@"Material 3 Gray для TikTok" subtitle:@"Единая серая палитра интерфейса"     on:isGlobalM3GrayEnabled() action:@selector(m3Changed:)      showDivider:YES];
    [self addM3SwitchRowInCard:cardSys y:60  icon:@"gear"            title:@"Компактная кнопка (⚙)"      subtitle:@"Маленький кружок вместо широкой пилюли" on:isCompactBtnEnabled()   action:@selector(compactChanged:) showDivider:YES];
    [self addM3SwitchRowInCard:cardSys y:120 icon:@"bolt.slash.fill" title:@"Отключить вибрацию"         subtitle:@"Тихий режим без Haptics-откликов"    on:isNoHapticsEnabled()    action:@selector(hapticsChanged:) showDivider:YES];
    [self addM3SwitchRowInCard:cardSys y:180 icon:@"globe"           title:@"Подмена региона"            subtitle:@"Включайте уже после входа в аккаунт" on:isRegionSpoofEnabled()  action:@selector(spoofChanged:)   showDivider:NO];

    yCursor = CGRectGetMaxY(cardSys.frame) + 18;
    [self.scrollView addSubview:[self makeSectionHeader:@"ПАМЯТЬ" x:24 y:yCursor]];
    yCursor += 24;

    UIButton *clearCardBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    clearCardBtn.frame = CGRectMake(16, yCursor, width - 32, 62);
    clearCardBtn.backgroundColor = cardColor;
    clearCardBtn.layer.cornerRadius = 24.0;
    [clearCardBtn addTarget:self action:@selector(clearCacheTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.scrollView addSubview:clearCardBtn];

    UIView *trashBox = [[UIView alloc] initWithFrame:CGRectMake(16, 13, 36, 36)];
    trashBox.backgroundColor = pillColor;
    trashBox.layer.cornerRadius = 11.0;
    trashBox.userInteractionEnabled = NO;
    [clearCardBtn addSubview:trashBox];

    UIImageView *trashIv = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"trash.fill"]];
    trashIv.tintColor = accentColor;
    trashIv.contentMode = UIViewContentModeScaleAspectFit;
    trashIv.frame = CGRectMake(8, 8, 20, 20);
    [trashBox addSubview:trashIv];

    UILabel *cacheTitle = [[UILabel alloc] initWithFrame:CGRectMake(64, 11, clearCardBtn.bounds.size.width - 80, 20)];
    cacheTitle.text = @"Очистить кэш TikTok";
    cacheTitle.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightSemibold];
    cacheTitle.textColor = textColor;
    cacheTitle.userInteractionEnabled = NO;
    [clearCardBtn addSubview:cacheTitle];

    self.cacheSubtitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(64, 32, clearCardBtn.bounds.size.width - 80, 15)];
    self.cacheSubtitleLabel.text = @"Подсчёт размера кэша...";
    self.cacheSubtitleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightRegular];
    self.cacheSubtitleLabel.textColor = m3SecondaryTextColor();
    self.cacheSubtitleLabel.userInteractionEnabled = NO;
    [clearCardBtn addSubview:self.cacheSubtitleLabel];

    yCursor = CGRectGetMaxY(clearCardBtn.frame) + 18;
    [self.scrollView addSubview:[self makeSectionHeader:[NSString stringWithFormat:@"РЕГИОН ЛЕНТЫ (%@)", getTargetRegion()] x:24 y:yCursor]];
    yCursor += 24;

    NSArray<NSDictionary<NSString *, NSString *> *> *regions = allRegions();
    NSInteger rows = (regions.count + 1) / 2;
    CGFloat gridCardH = 24.0 + rows * 52.0;

    UIView *cardReg = [[UIView alloc] initWithFrame:CGRectMake(16, yCursor, width - 32, gridCardH)];
    cardReg.backgroundColor = cardColor;
    cardReg.layer.cornerRadius = cardRadius;
    [self.scrollView addSubview:cardReg];

    NSString *currentRegion = getTargetRegion();
    CGFloat colW = (cardReg.bounds.size.width - 32.0 - 8.0) / 2.0;

    for (NSInteger i = 0; i < (NSInteger)regions.count; i++) {
        NSDictionary *reg = regions[i];
        BOOL isSelected = [currentRegion isEqualToString:reg[@"code"]];
        UIColor *btnTextColor = isSelected ? bgColor : textColor;

        NSInteger row = i / 2;
        NSInteger col = i % 2;
        CGFloat bx = 16.0 + col * (colW + 8.0);
        CGFloat by = 16.0 + row * 52.0;

        NSString *labelStr = isSelected
            ? [NSString stringWithFormat:@"✓ %@ %@", reg[@"flag"], reg[@"name"]]
            : [NSString stringWithFormat:@"%@ %@", reg[@"flag"], reg[@"name"]];

        UIButtonConfiguration *config = [UIButtonConfiguration plainButtonConfiguration];
        config.attributedTitle = [[NSAttributedString alloc] initWithString:labelStr
                                                                 attributes:@{
            NSFontAttributeName: [UIFont systemFontOfSize:13.5 weight:(isSelected ? UIFontWeightBold : UIFontWeightMedium)],
            NSForegroundColorAttributeName: btnTextColor
        }];
        config.contentInsets = NSDirectionalEdgeInsetsMake(0, 12, 0, 10);
        config.background.backgroundColor = isSelected ? accentColor : pillColor;
        config.background.cornerRadius = 18.0;

        UIButton *btn = [UIButton buttonWithConfiguration:config primaryAction:nil];
        btn.frame = CGRectMake(bx, by, colW, 44);
        btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        btn.tag = i;
        [btn addTarget:self action:@selector(regionButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
        [cardReg addSubview:btn];
    }

    self.scrollView.contentSize = CGSizeMake(width, CGRectGetMaxY(cardReg.frame) + 34);
}

- (void)wmChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModNoWatermarkKey];
    refreshSettingsCache();
    [self rebuildUI];
}

- (void)adChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModAdBlockKey];
    refreshSettingsCache();
    [self rebuildUI];
}

- (void)doubleTapChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModNoDoubleTapKey];
    refreshSettingsCache();
    [self rebuildUI];
}

- (void)hapticsChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModNoHapticsKey];
    refreshSettingsCache();
    [self rebuildUI];
}

- (void)spoofChanged:(UISwitch *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:sender.isOn forKey:kModRegionSpoofKey];
    refreshSettingsCache();
    [self rebuildUI];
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
    [self rebuildUI];
}

- (void)clearCacheTapped {
    NSString *msg = clearAppCache();
    [self updateCacheSizeAsync];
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
        UISheetPresentationController *sheet = settingsVC.sheetPresentationController;
        if (sheet) {
            sheet.detents = @[UISheetPresentationControllerDetent.largeDetent, UISheetPresentationControllerDetent.mediumDetent];
            sheet.prefersGrabberVisible = YES;
            sheet.preferredCornerRadius = 32.0;
        }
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

%hook NSBundle
- (NSString *)bundleIdentifier {
    if (self == [NSBundle mainBundle]) {
        return @"com.zhiliaoapp.musically";
    }
    return %orig;
}
- (id)objectForInfoDictionaryKey:(NSString *)key {
    if (self == [NSBundle mainBundle] && [key isEqualToString:@"CFBundleIdentifier"]) {
        return @"com.zhiliaoapp.musically";
    }
    return %orig;
}
%end

%ctor {
    refreshSettingsCache();
}
