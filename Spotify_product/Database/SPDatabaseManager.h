//
//  SPDatabaseManager.h
//  Spotify_MusicPlayer
//
//  WCDB 持久化管理器（纯 Objective-C 对外接口，C++ 实现严格隔离在 .mm 内）：
//  - 独立串行队列 com.sp.database.serial，零主线程阻塞
//  - 完整覆盖用户、歌曲、歌单、搜索历史、收藏、播放历史、下载 10 张表
//

#import <Foundation/Foundation.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SPDatabaseManager : NSObject

+ (instancetype)sharedManager;

/// 启动时初始化数据库与建表
- (void)setupDatabase;

#pragma mark - User
- (void)saveUser:(SPUserModel *)user completion:(nullable void (^)(BOOL success))completion;
- (void)fetchUserByUsername:(NSString *)username completion:(void (^)(SPUserModel * _Nullable user))completion;
- (void)fetchUserById:(NSString *)userId completion:(void (^)(SPUserModel * _Nullable user))completion;
- (void)updateNickname:(NSString *)nickname forUserId:(NSString *)userId completion:(nullable void (^)(BOOL success))completion;

#pragma mark - Song Cache
- (void)saveSong:(SPSongModel *)song;
- (void)saveSongs:(NSArray<SPSongModel *> *)songs;
- (void)fetchSongById:(NSString *)songId completion:(void (^)(SPSongModel * _Nullable song))completion;

#pragma mark - Playlists
- (void)createPlaylist:(SPPlaylistModel *)playlist completion:(nullable void (^)(BOOL success))completion;
- (void)deletePlaylist:(NSString *)playlistId completion:(nullable void (^)(BOOL success))completion;
- (void)fetchPlaylistsForUserId:(NSString *)userId completion:(void (^)(NSArray<SPPlaylistModel *> *playlists))completion;
- (void)addSong:(SPSongModel *)song toPlaylistId:(NSString *)playlistId completion:(nullable void (^)(BOOL success))completion;
- (void)removeSongId:(NSString *)songId fromPlaylistId:(NSString *)playlistId completion:(nullable void (^)(BOOL success))completion;
- (void)fetchSongsInPlaylistId:(NSString *)playlistId completion:(void (^)(NSArray<SPSongModel *> *songs))completion;

#pragma mark - Favorites (Songs / Artists / Albums / Playlists)
- (void)setFavorite:(BOOL)isFav targetType:(SPFavoriteTargetType)type targetId:(NSString *)targetId userId:(NSString *)userId completion:(nullable void (^)(BOOL success))completion;
- (void)isFavoriteTargetType:(SPFavoriteTargetType)type targetId:(NSString *)targetId userId:(NSString *)userId completion:(void (^)(BOOL isFav))completion;
- (void)fetchFavoriteSongsForUserId:(NSString *)userId completion:(void (^)(NSArray<SPSongModel *> *songs))completion;
- (void)fetchFavoriteIdsForTargetType:(SPFavoriteTargetType)type userId:(NSString *)userId completion:(void (^)(NSArray<NSString *> *targetIds))completion;

#pragma mark - Search History
- (void)saveSearchKeyword:(NSString *)keyword forUserId:(NSString *)userId;
- (void)fetchSearchHistoryForUserId:(NSString *)userId limit:(NSInteger)limit completion:(void (^)(NSArray<SPSearchHistoryModel *> *items))completion;
- (void)deleteSearchKeyword:(NSString *)keyword forUserId:(NSString *)userId completion:(nullable void (^)(void))completion;
- (void)clearSearchHistoryForUserId:(NSString *)userId completion:(nullable void (^)(void))completion;

#pragma mark - Play History
- (void)recordPlaySong:(SPSongModel *)song forUserId:(NSString *)userId;
- (void)fetchPlayHistoryForUserId:(NSString *)userId limit:(NSInteger)limit completion:(void (^)(NSArray<SPPlayHistoryModel *> *items))completion;
- (void)clearPlayHistoryForUserId:(NSString *)userId completion:(nullable void (^)(void))completion;

#pragma mark - Downloads
- (void)saveDownload:(SPDownloadModel *)download;
- (void)deleteDownloadForSongId:(NSString *)songId userId:(NSString *)userId completion:(nullable void (^)(void))completion;
- (void)fetchDownloadsForUserId:(NSString *)userId completion:(void (^)(NSArray<SPDownloadModel *> *items))completion;
- (void)fetchDownloadForSongId:(NSString *)songId userId:(NSString *)userId completion:(void (^)(SPDownloadModel * _Nullable item))completion;

@end

NS_ASSUME_NONNULL_END
