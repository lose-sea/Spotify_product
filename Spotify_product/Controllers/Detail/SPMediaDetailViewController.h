//
//  SPMediaDetailViewController.h
//  Spotify_MusicPlayer
//
//  统一 Spotify 详情页（歌单 / 我喜欢的歌曲 / 专辑 / 艺人）：
//  - 顶部封面取色渐变（UI_SPEC.md 1.2 & 3.5）
//  - 绿色圆形播放大按钮 + 曲目列表 + 收藏/下载/加入歌单操作
//

#import <UIKit/UIKit.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SPMediaDetailKind) {
    SPMediaDetailKindOnlinePlaylist = 0,
    SPMediaDetailKindLocalPlaylist  = 1,
    SPMediaDetailKindLikedSongs     = 2,
    SPMediaDetailKindAlbum          = 3,
    SPMediaDetailKindArtist         = 4,
};

@interface SPMediaDetailViewController : UIViewController

+ (instancetype)likedSongsViewController;
+ (instancetype)detailWithLocalPlaylist:(SPPlaylistModel *)playlist;
+ (instancetype)detailWithOnlinePlaylist:(SPPlaylistModel *)playlist;
+ (instancetype)detailWithAlbum:(SPAlbumModel *)album;
+ (instancetype)detailWithArtist:(SPArtistModel *)artist;

@end

NS_ASSUME_NONNULL_END
