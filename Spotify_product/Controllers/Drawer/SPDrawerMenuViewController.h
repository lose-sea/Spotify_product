//
//  SPDrawerMenuViewController.h
//  Spotify_MusicPlayer
//
//  Spotify 原版侧滑抽屉菜单（严格对齐真机截图 d580f317）：
//  - 宽 86% 屏宽，右侧露出 14% 半透明黑色遮罩
//  - 支持点击遮罩关闭、左滑跟手拖拽关闭（含边界控制与松手自动吸附）
//  - 内置黑夜/白天模式实时切换开关
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPDrawerMenuViewController : UIViewController

@property (nonatomic, copy) NSString *username;

@property (nonatomic, copy, nullable) void (^onTapProfile)(void);
@property (nonatomic, copy, nullable) void (^onTapRecent)(void);
@property (nonatomic, copy, nullable) void (^onTapDownloads)(void);
@property (nonatomic, copy, nullable) void (^onTapSettings)(void);
@property (nonatomic, copy, nullable) void (^onLogout)(void);

- (instancetype)initWithUsername:(NSString *)username;

/// 在宿主控制器上以侧滑动画展开抽屉
- (void)showInParentViewController:(UIViewController *)parentVC;

/// 收起抽屉并移除（可在完成后执行页面跳转）
- (void)dismissWithCompletion:(nullable void (^)(void))completion;

@end

NS_ASSUME_NONNULL_END
