#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

// Ключи для сохранения выбранного региона
static NSString * const kModRegionKey = @"MyTikTokMod_SelectedRegion";
static NSString * const kModMccMncKey = @"MyTikTokMod_SelectedMccMnc";

// Получение текущего выбранного региона (по умолчанию US)
static NSString *getTargetRegion() {
    NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:kModRegionKey];
    return saved ? saved : @"US";
}

static NSString *getTargetMccMnc() {
    NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:kModMccMncKey];
    return saved ? saved : @"310410";
}

// =========================================================================
// 1. ПОДМЕНА НА УРОВНЕ СЕТЕВЫХ ЗАПРОСОВ (Как в GTok / BHTikTok)
// =========================================================================
static NSURL *rewriteTikTokURL(NSURL *originalURL) {
    if (!originalURL) return originalURL;
    
    NSString *urlString = originalURL.absoluteString;
    // Фильтруем только запросы к API TikTok / ByteDance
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

// =========================================================================
// 2. ПОДМЕНА СИСТЕМНОЙ ЛОКАЛИ (Актуально для iOS 26/27)
// =========================================================================
%hook NSLocale

- (NSString *)countryCode {
    return getTargetRegion();
}

- (id)objectForKey:(NSLocaleKey)key {
    if ([key isEqualToString:NSLocaleCountryCode]) {
        return getTargetRegion();
    }
    return %orig;
}

%end

// =========================================================================
// 3. МЕНЮ ВЫБОРА РЕГИОНА ВНУТРИ TIKTOK (Вызов встряхиванием телефона)
// =========================================================================
static void showRegionMenu() {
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

    NSString *title = [NSString stringWithFormat:@"Настройки мода (Текущий: %@)", getTargetRegion()];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:@"Выберите регион ленты (после выбора перезапустите TikTok):"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];

    NSArray *regions = @[
        @{@"name": @"🇺🇸 США (US)", @"code": @"US", @"mcc": @"310410"},
        @{@"name": @"🇩🇪 Германия (DE)", @"code": @"DE", @"mcc": @"26201"},
        @{@"name": @"🇬🇧 Великобритания (GB)", @"code": @"GB", @"mcc": @"23415"},
        @{@"name": @"🇰🇿 Казахстан (KZ)", @"code": @"KZ", @"mcc": @"40101"},
        @{@"name": @"🇧🇾 Беларусь (BY)", @"code": @"BY", @"mcc": @"25701"},
        @{@"name": @"🇯🇵 Япония (JP)", @"code": @"JP", @"mcc": @"44010"}
    ];

    for (NSDictionary *reg in regions) {
        UIAlertAction *action = [UIAlertAction actionWithTitle:reg[@"name"] style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
            [[NSUserDefaults standardUserDefaults] setObject:reg[@"code"] forKey:kModRegionKey];
            [[NSUserDefaults standardUserDefaults] setObject:reg[@"mcc"] forKey:kModMccMncKey];
            [[NSUserDefaults standardUserDefaults] synchronize];
        }];
        [alert addAction:action];
    }

    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [rootVC presentViewController:alert animated:YES completion:nil];
}

// Перехват жеста встряхивания (Shake) для открытия меню
%hook UIWindow

- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    %orig;
    if (motion == UIEventSubtypeMotionShake) {
        showRegionMenu();
    }
}

%end
