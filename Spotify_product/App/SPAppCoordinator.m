//
//  SPAppCoordinator.m
//  Spotify_MusicPlayer
//

#import "SPAppCoordinator.h"
#import "SPThemeManager.h"
#import "SPUserService.h"
#import "SPDownloadManager.h"
#import "SPLoginViewController.h"
#import "SPRegisterViewController.h"
#import "SPMainTabBarController.h"

@interface SPAppCoordinator ()

@property (nonatomic, strong) UIWindow *window;

@end

@implementation SPAppCoordinator

- (void)startInWindow:(UIWindow *)window {
    self.window = window;
    [[SPThemeManager sharedManager] applyThemeToWindow:window];

    // 先挂一个空白占位防止异步恢复 Keychain 期间黑屏
    UIViewController *splash = [[UIViewController alloc] init];
    splash.view.backgroundColor = [UIColor systemBackgroundColor];
    self.window.rootViewController = splash;
    [window makeKeyAndVisible];

    BOOL skipLogin = [[NSProcessInfo processInfo].arguments containsObject:@"-sp_skip_login"];
    __weak typeof(self) weakSelf = self;
    if (skipLogin) {
        [[SPUserService sharedService] ensureDemoSessionWithCompletion:^(SPUserModel *user) {
            [[SPDownloadManager sharedManager] loadDownloadsForCurrentUser];
            [weakSelf showMainFlowWithUsername:(user.nickname.length > 0 ? user.nickname : user.username) animated:NO];
        }];
    } else {
        [[SPUserService sharedService] restoreSessionWithCompletion:^(SPUserModel * _Nullable user) {
            if (user) {
                [[SPDownloadManager sharedManager] loadDownloadsForCurrentUser];
                [weakSelf showMainFlowWithUsername:(user.nickname.length > 0 ? user.nickname : user.username) animated:NO];
            } else {
                [weakSelf showAuthFlowAnimated:NO];
            }
        }];
    }
}

- (void)showAuthFlowAnimated:(BOOL)animated {
    SPLoginViewController *loginVC = [[SPLoginViewController alloc] init];
    UINavigationController *authNav = [[UINavigationController alloc] initWithRootViewController:loginVC];
    authNav.navigationBar.tintColor = [UIColor labelColor];

    __weak typeof(self) weakSelf = self;
    __weak UINavigationController *weakNav = authNav;

    loginVC.onLoginSuccess = ^(NSString *username) {
        [[SPDownloadManager sharedManager] loadDownloadsForCurrentUser];
        [weakSelf showMainFlowWithUsername:username animated:YES];
    };

    loginVC.onTapRegister = ^{
        SPRegisterViewController *registerVC = [[SPRegisterViewController alloc] init];
        registerVC.onRegisterSuccess = ^(NSString *username) {
            [[SPDownloadManager sharedManager] loadDownloadsForCurrentUser];
            [weakSelf showMainFlowWithUsername:username animated:YES];
        };
        [weakNav pushViewController:registerVC animated:YES];
    };

    [self setRootViewController:authNav animated:animated];
}

- (void)showMainFlowWithUsername:(NSString *)username animated:(BOOL)animated {
    SPMainTabBarController *mainTabBarVC = [[SPMainTabBarController alloc] initWithUsername:username];

    __weak typeof(self) weakSelf = self;
    mainTabBarVC.onLogout = ^{
        [[SPUserService sharedService] logout];
        [weakSelf showAuthFlowAnimated:YES];
    };

    [self setRootViewController:mainTabBarVC animated:animated];
}

#pragma mark - Private

- (void)setRootViewController:(UIViewController *)viewController animated:(BOOL)animated {
    if (!animated) {
        self.window.rootViewController = viewController;
        return;
    }
    [UIView transitionWithView:self.window
                      duration:0.28
                       options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{
        self.window.rootViewController = viewController;
    } completion:nil];
}

@end
