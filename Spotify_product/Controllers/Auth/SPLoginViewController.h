//
//  SPLoginViewController.h
//  Spotify_MusicPlayer
//
//  Spotify 风格登录页（阶段 3.1 使用 Mock 校验，阶段 5 接入 WCDB + Keychain 持久化认证）。
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPLoginViewController : UIViewController

/// 登录成功回调（由 SPAppCoordinator 注入，VC 本身不负责切换根控制器）
@property (nonatomic, copy, nullable) void (^onLoginSuccess)(NSString *username);

/// 点击「免费注册」回调（交由协调器 push 注册页，保持页面解耦）
@property (nonatomic, copy, nullable) void (^onTapRegister)(void);

@end

NS_ASSUME_NONNULL_END
