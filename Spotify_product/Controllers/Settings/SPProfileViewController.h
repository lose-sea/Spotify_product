//
//  SPProfileViewController.h
//  Spotify_MusicPlayer
//
//  Spotify 原版个人资料页（从侧滑抽屉点击「查看个人资料」进入）：
//  顶部暖色渐变头 + 大圆头像 + 昵称 + 粉丝/关注统计 + 「编辑」昵称按钮 + 公开歌单列表。
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPProfileViewController : UIViewController

@property (nonatomic, copy) NSString *username;

- (instancetype)initWithUsername:(NSString *)username;

@end

NS_ASSUME_NONNULL_END
