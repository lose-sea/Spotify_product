//
//  SPMainTabBarController.h
//  Spotify_MusicPlayer
//
//  主界面 5-Tab 根控制器（严格对齐真机截图实测顺序）：
//  0: 主页 | 1: 搜索 | 2: 音乐库 | 3: Premium | 4: 创建（拦截弹出底部新建面板）
//  并持有全局唯一悬浮 SPMiniPlayerView，切换 Tab 或 Push 详情页时不销毁不闪烁。
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class SPMiniPlayerView;

@interface SPMainTabBarController : UITabBarController

/// 当前登录用户名
@property (nonatomic, copy) NSString *username;

/// 退出登录回调（交回 SPAppCoordinator 切回登录页）
@property (nonatomic, copy, nullable) void (^onLogout)(void);

/// 全局悬浮迷你播放器（只读暴露，便于外部或播放器管理器同步状态）
@property (nonatomic, strong, readonly) SPMiniPlayerView *miniPlayerView;

/// 初始化主 TabBar 控制器
- (instancetype)initWithUsername:(NSString *)username;

@end

NS_ASSUME_NONNULL_END
