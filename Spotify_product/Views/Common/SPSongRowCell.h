//
//  SPSongRowCell.h
//  Spotify_MusicPlayer
//
//  通用 Spotify 歌曲列表行（48x48 封面 + 标题 + 艺人/离线/试听角标 + 更多按钮）
//

#import <UIKit/UIKit.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SPSongRowCell : UITableViewCell

@property (nonatomic, copy, nullable) void (^onTapMore)(void);

- (void)configureWithSong:(SPSongModel *)song
             isPlayingNow:(BOOL)isPlayingNow
             isDownloaded:(BOOL)isDownloaded
               indexLabel:(nullable NSString *)indexLabel;

@end

NS_ASSUME_NONNULL_END
