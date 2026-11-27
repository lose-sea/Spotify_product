//
//  SPRegisterViewController.h
//  Spotify_MusicPlayer
//
//  Spotify 风格注册页（由登录页 push 进入）。
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPRegisterViewController : UIViewController

/// 注册成功回调（传回用户名，由 SPAppCoordinator 负责进入主界面）
@property (nonatomic, copy, nullable) void (^onRegisterSuccess)(NSString *username);

@end

NS_ASSUME_NONNULL_END
