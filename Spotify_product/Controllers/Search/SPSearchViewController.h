//
//  SPSearchViewController.h
//  Spotify_MusicPlayer
//
//  Spotify 原版搜索页（对照真机截图 411a 与 88c8）：
//  - 搜索主页：头像 + 「搜索」大标题 + 纯白搜索触发条 + 彩色倾斜封面分类网格 + 发现新内容
//  - 搜索输入态：点击搜索条进入实时输入 + 最近搜索历史列表（阶段 4 将接入真实网易云 API）
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPSearchViewController : UIViewController

@property (nonatomic, copy, nullable) void (^onTapAvatar)(void);
@property (nonatomic, copy, nullable) void (^onSelectTrack)(NSString *title, NSString *artist, UIColor *accentColor);

- (instancetype)initWithUsername:(NSString *)username;

@end

NS_ASSUME_NONNULL_END
