//
//  SPLibraryViewController.h
//  Spotify_MusicPlayer
//
//  Spotify 原版音乐库页（对照 UI_SPEC.md 3.3 节）：
//  - 头像 + 「音乐库」大标题 + 新建歌单 (+) 按钮
//  - 筛选 Chip（全部 / 歌单 / 艺人 / 已下载）
//  - 置顶「我喜欢的歌曲」+ 用户自建歌单（WCDB 持久化）+ 关注艺人 + 快速入口
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPLibraryViewController : UIViewController

@property (nonatomic, copy, nullable) void (^onTapAvatar)(void);
@property (nonatomic, copy, nullable) void (^onTapCreatePlaylist)(void);
@property (nonatomic, copy, nullable) void (^onTapDownloads)(void);

- (instancetype)initWithUsername:(NSString *)username;

@end

NS_ASSUME_NONNULL_END
