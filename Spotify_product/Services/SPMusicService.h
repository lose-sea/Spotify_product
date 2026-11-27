//
//  SPMusicService.h
//  Spotify_MusicPlayer
//
//  音乐业务服务层：
//  - 首页推荐歌单 (/personalized)、推荐新歌 (/personalized/newsong)、热门歌手 (/top/artists)、最新专辑 (/album/newest)
//  - 歌单/专辑/歌手详情
//  - 音频直链获取（10 分钟内存短缓存，绝不存库，自动 HTTPS 升级 + iTunes 兜底）
//

#import <Foundation/Foundation.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SPMusicService : NSObject

+ (instancetype)sharedService;

/// 获取精选推荐歌单（真实摄影封面）
- (void)fetchPersonalizedPlaylistsWithLimit:(NSInteger)limit
                                 completion:(void (^)(NSArray<SPPlaylistModel *> *playlists, SPDataSourceType source, NSError * _Nullable error))completion;

/// 获取推荐新歌
- (void)fetchRecommendedNewSongsWithLimit:(NSInteger)limit
                               completion:(void (^)(NSArray<SPSongModel *> *songs, SPDataSourceType source, NSError * _Nullable error))completion;

/// 获取热门歌手（真实歌手头像，用于首页电台/最爱艺人/音乐库）
- (void)fetchTopArtistsWithLimit:(NSInteger)limit
                      completion:(void (^)(NSArray<SPArtistModel *> *artists, SPDataSourceType source, NSError * _Nullable error))completion;

/// 获取最新专辑（真实专辑封面）
- (void)fetchNewestAlbumsWithLimit:(NSInteger)limit
                        completion:(void (^)(NSArray<SPAlbumModel *> *albums, SPDataSourceType source, NSError * _Nullable error))completion;

/// 获取榜单歌单
- (void)fetchTopPlaylistsWithLimit:(NSInteger)limit
                        completion:(void (^)(NSArray<SPPlaylistModel *> *playlists, SPDataSourceType source, NSError * _Nullable error))completion;

/// 获取歌单详情及歌曲列表
- (void)fetchPlaylistDetailWithId:(NSString *)playlistId
                       completion:(void (^)(SPPlaylistModel * _Nullable playlist, NSArray<SPSongModel *> *songs, NSError * _Nullable error))completion;

/// 获取专辑详情及歌曲列表
- (void)fetchAlbumDetailWithId:(NSString *)albumId
                    completion:(void (^)(SPAlbumModel * _Nullable album, NSArray<SPSongModel *> *songs, NSError * _Nullable error))completion;

/// 获取歌手详情及热门歌曲
- (void)fetchArtistDetailWithId:(NSString *)artistId
                     completion:(void (^)(SPArtistModel * _Nullable artist, NSArray<SPSongModel *> *hotSongs, NSError * _Nullable error))completion;

/// 获取歌曲可播直链（10 分钟内存短缓存 + HTTP->HTTPS + 三态识别 + iTunes 兜底）
- (void)fetchAudioURLForSong:(SPSongModel *)song
                  completion:(void (^)(NSString * _Nullable audioURL, SPSongPlayability playability, NSString * _Nullable sourceHint))completion;

/// 清除内存音频 URL 短缓存
- (void)clearAudioURLCache;

@end

NS_ASSUME_NONNULL_END
