//
//  SceneDelegate.m
//  Spotify_MusicPlayer
//
//  窗口场景生命周期入口：
//  已移除 Main.storyboard，改为纯代码创建 UIWindow 并交由 SPAppCoordinator 装配首屏。
//

#import "SceneDelegate.h"
#import "SPAppCoordinator.h"

@interface SceneDelegate ()

/// 持有应用级路由协调器，避免创建后立即被 ARC 释放
@property (nonatomic, strong) SPAppCoordinator *appCoordinator;

@end

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    if (![scene isKindOfClass:[UIWindowScene class]]) {
        return;
    }

    // 1. 纯代码创建与当前 UIWindowScene 绑定的 UIWindow
    UIWindowScene *windowScene = (UIWindowScene *)scene;
    UIWindow *window = [[UIWindow alloc] initWithWindowScene:windowScene];
    self.window = window;

    // 2. 交由 SPAppCoordinator 启动首屏并应用主题
    self.appCoordinator = [[SPAppCoordinator alloc] init];
    [self.appCoordinator startInWindow:window];
}

- (void)sceneDidDisconnect:(UIScene *)scene {}
- (void)sceneDidBecomeActive:(UIScene *)scene {}
- (void)sceneWillResignActive:(UIScene *)scene {}
- (void)sceneWillEnterForeground:(UIScene *)scene {}
- (void)sceneDidEnterBackground:(UIScene *)scene {}

@end
