//
//  SPAppCoordinator.h
//  Spotify_MusicPlayer
//
//  应用级路由协调器：
//  负责接收 UIWindow、初始化全局主题，并管理「认证流（登录/注册）」与「主界面」的顶层切换。
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPAppCoordinator : NSObject

/// 绑定窗口并启动首屏流程
- (void)startInWindow:(UIWindow *)window;

/// 切换到登录 / 注册认证流
- (void)showAuthFlowAnimated:(BOOL)animated;

/// 切换到主界面（阶段 3.2 将替换为 5-Tab 主容器）
- (void)showMainFlowWithUsername:(NSString *)username animated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
