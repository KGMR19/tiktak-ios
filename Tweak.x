#import <UIKit/UIKit.h>
#import <CoreTelephony/CTCarrier.h>

// 1. Подменяем данные SIM-карты на системном уровне (помогает для смены региона)
%hook CTCarrier

- (NSString *)isoCountryCode {
    return @"us"; // Код страны (us, de, kz, by и т.д.)
}

- (NSString *)mobileCountryCode {
    return @"310"; // MCC код США
}

- (NSString *)mobileNetworkCode {
    return @"410"; // MNC код
}

%end

// 2. Показываем уведомление при запуске, что ваш мод загрузился
%hook UIApplication

- (void)setDelegate:(id<UIApplicationDelegate>)delegate {
    %orig;

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIWindow *keyWindow = nil;
        for (UIWindow *window in [UIApplication sharedApplication].windows) {
            if (window.isKeyWindow) {
                keyWindow = window;
                break;
            }
        }
        
        UIViewController *rootVC = keyWindow.rootViewController;
        if (rootVC) {
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"MyTikTokMod"
                                                                           message:@"Свой .dylib успешно загружен!"
                                                                    preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"ОК" style:UIAlertActionStyleDefault handler:nil]];
            [rootVC presentViewController:alert animated:YES completion:nil];
        }
    });
}

%end
