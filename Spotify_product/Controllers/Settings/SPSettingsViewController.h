//
//  SPSettingsViewController.h
//  Spotify_MusicPlayer
//
//  设置和隐私页（深浅主题切换、本地服务状态、缓存清理、历史清理、退出登录）
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPSettingsViewController : UIViewController

@property (nonatomic, copy, nullable) void (^onLogout)(void);

@end

NS_ASSUME_NONNULL_END
