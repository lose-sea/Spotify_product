//
//  SPLyricService.h
//  Spotify_MusicPlayer
//
//  歌词服务：网易云 /lyric 同源优先 + LRCLIB 公开接口兜底 + 内存缓存
//

#import <Foundation/Foundation.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SPLyricService : NSObject

+ (instancetype)sharedService;

- (void)fetchLyricForSong:(SPSongModel *)song
               completion:(void (^)(SPLyricModel *lyric))completion;

@end

NS_ASSUME_NONNULL_END
