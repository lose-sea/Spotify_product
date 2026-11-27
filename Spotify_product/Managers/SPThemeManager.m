//
//  SPThemeManager.m
//  Spotify_MusicPlayer
//

#import "SPThemeManager.h"
#import "SPConstants.h"
#import "UIImage+SPDominantColor.h"

@interface SPThemeManager ()
@property (nonatomic, weak) UIWindow *window;
@property (nonatomic, assign, readwrite) BOOL isDarkMode;
@end

@implementation SPThemeManager

+ (instancetype)sharedManager {
    static SPThemeManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPThemeManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        BOOL isLight = [[NSUserDefaults standardUserDefaults] boolForKey:SPThemeStyleStorageKey];
        _isDarkMode = !isLight;
    }
    return self;
}

- (void)applyThemeToWindow:(UIWindow *)window {
    self.window = window;
    [self syncWindowInterfaceStyleAnimated:NO];
}
  
- (void)toggleTheme {
    self.isDarkMode = !self.isDarkMode;
    [[NSUserDefaults standardUserDefaults] setBool:!self.isDarkMode forKey:SPThemeStyleStorageKey];
    [self syncWindowInterfaceStyleAnimated:YES];
}

+ (UIColor *)dominantColorFromImage:(nullable UIImage *)image {
    if (!image) {
        return [UIColor colorWithRed:21.0/255.0 green:82.0/255.0 blue:64.0/255.0 alpha:1.0];
    }
    return [image sp_dominantColor];
}

#pragma mark - Private

- (void)syncWindowInterfaceStyleAnimated:(BOOL)animated {
    if (!self.window) return;
    UIUserInterfaceStyle targetStyle = self.isDarkMode ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight;
    if (!animated) {
        self.window.overrideUserInterfaceStyle = targetStyle;
        return;
    }
    [UIView transitionWithView:self.window
                      duration:0.25
                       options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{
        self.window.overrideUserInterfaceStyle = targetStyle;
    } completion:nil];
}

@end
