//
//  SPModels.h
//  Spotify_MusicPlayer
//
//  全量核心数据模型定义（纯 Objective-C，供 Service / Manager / UI / WCDB 共用）
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SPDataSourceType) {
    SPDataSourceTypeNetease = 0,
    SPDataSourceTypeITunes  = 1,
    SPDataSourceTypeMock    = 2,
};

typedef NS_ENUM(NSInteger, SPSongPlayability) {
    SPSongPlayabilityFull        = 0,
    SPSongPlayabilityTrial       = 1,
    SPSongPlayabilityUnavailable = 2,
};

typedef NS_ENUM(NSInteger, SPDownloadStatus) {
    SPDownloadStatusWaiting     = 0,
    SPDownloadStatusDownloading = 1,
    SPDownloadStatusPaused      = 2,
    SPDownloadStatusCompleted   = 3,
    SPDownloadStatusFailed      = 4,
};

typedef NS_ENUM(NSInteger, SPFavoriteTargetType) {
    SPFavoriteTargetTypeSong     = 0,
    SPFavoriteTargetTypeAlbum    = 1,
    SPFavoriteTargetTypePlaylist = 2,
    SPFavoriteTargetTypeArtist   = 3,
};

#pragma mark - SPUserModel

@interface SPUserModel : NSObject
@property (nonatomic, copy) NSString *userId;
@property (nonatomic, copy) NSString *username;
@property (nonatomic, copy) NSString *nickname;
@property (nonatomic, copy, nullable) NSString *avatarURL;
@property (nonatomic, copy, nullable) NSString *bio;
@property (nonatomic, copy) NSString *passwordSalt;
@property (nonatomic, copy) NSString *passwordHash;
@property (nonatomic, assign) double createdAt;
@property (nonatomic, assign) double updatedAt;
@end

#pragma mark - SPSongModel

@interface SPSongModel : NSObject
@property (nonatomic, copy) NSString *songId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy, nullable) NSString *artistId;
@property (nonatomic, copy) NSString *artistName;
@property (nonatomic, copy, nullable) NSString *albumId;
@property (nonatomic, copy, nullable) NSString *albumName;
@property (nonatomic, copy, nullable) NSString *coverURL;
@property (nonatomic, assign) NSTimeInterval duration;
@property (nonatomic, assign) SPDataSourceType source;
@property (nonatomic, assign) SPSongPlayability playability;
@property (nonatomic, assign) double updatedAt;
/// 仅内存临时使用（不存入数据库），用于 iTunes 30s 试听直链等
@property (nonatomic, copy, nullable) NSString *ephemeralAudioURL;

/// 从网易云 song JSON（兼容 /song/detail、/search、/personalized/newsong）构造
+ (nullable instancetype)songFromNeteaseDict:(NSDictionary *)dict;
/// 从 iTunes Search result 构造
+ (nullable instancetype)songFromITunesDict:(NSDictionary *)dict;
/// 提取纯数字网易云 ID（如果是 ne_ 前缀）
- (nullable NSString *)neteaseNumericId;
@end

#pragma mark - SPAlbumModel

@interface SPAlbumModel : NSObject
@property (nonatomic, copy) NSString *albumId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy, nullable) NSString *artistId;
@property (nonatomic, copy) NSString *artistName;
@property (nonatomic, copy, nullable) NSString *coverURL;
@property (nonatomic, assign) double publishTime;
@property (nonatomic, assign) NSInteger trackCount;
@property (nonatomic, copy, nullable) NSString *summary;

+ (nullable instancetype)albumFromNeteaseDict:(NSDictionary *)dict;
+ (nullable instancetype)albumFromITunesDict:(NSDictionary *)dict;
- (nullable NSString *)neteaseNumericId;
@end

#pragma mark - SPArtistModel

@interface SPArtistModel : NSObject
@property (nonatomic, copy) NSString *artistId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy, nullable) NSString *avatarURL;
@property (nonatomic, copy, nullable) NSString *briefDesc;
@property (nonatomic, assign) NSInteger followerCount;

+ (nullable instancetype)artistFromNeteaseDict:(NSDictionary *)dict;
+ (nullable instancetype)artistFromITunesDict:(NSDictionary *)dict;
- (nullable NSString *)neteaseNumericId;
@end

#pragma mark - SPPlaylistModel

@interface SPPlaylistModel : NSObject
@property (nonatomic, copy) NSString *playlistId;
@property (nonatomic, copy) NSString *userId;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy, nullable) NSString *descriptionText;
@property (nonatomic, copy, nullable) NSString *coverURL;
@property (nonatomic, assign) BOOL isUserCreated;
@property (nonatomic, assign) NSInteger songCount;
@property (nonatomic, assign) double createdAt;
@property (nonatomic, assign) double updatedAt;
/// 仅展示用创建者昵称
@property (nonatomic, copy, nullable) NSString *creatorName;

+ (nullable instancetype)playlistFromNeteaseDict:(NSDictionary *)dict;
- (nullable NSString *)neteaseNumericId;
@end

#pragma mark - SPPlaylistSongModel

@interface SPPlaylistSongModel : NSObject
@property (nonatomic, assign) NSInteger recordId;
@property (nonatomic, copy) NSString *playlistId;
@property (nonatomic, copy) NSString *songId;
@property (nonatomic, assign) NSInteger sortOrder;
@property (nonatomic, assign) double addedAt;
@end

#pragma mark - SPSearchHistoryModel

@interface SPSearchHistoryModel : NSObject
@property (nonatomic, assign) NSInteger recordId;
@property (nonatomic, copy) NSString *userId;
@property (nonatomic, copy) NSString *keyword;
@property (nonatomic, assign) double searchedAt;
@end

#pragma mark - SPDownloadModel

@interface SPDownloadModel : NSObject
@property (nonatomic, copy) NSString *downloadId;
@property (nonatomic, copy) NSString *userId;
@property (nonatomic, copy) NSString *songId;
@property (nonatomic, assign) SPDownloadStatus status;
@property (nonatomic, assign) double progress;
@property (nonatomic, assign) int64_t totalBytes;
@property (nonatomic, assign) int64_t downloadedBytes;
@property (nonatomic, copy, nullable) NSString *relativeFilePath;
@property (nonatomic, copy, nullable) NSString *resumeDataPath;
@property (nonatomic, copy, nullable) NSString *errorMessage;
@property (nonatomic, assign) double createdAt;
@property (nonatomic, assign) double updatedAt;

/// 内存关联歌曲元数据（不入 download 表）
@property (nonatomic, strong, nullable) SPSongModel *song;
@end

#pragma mark - SPFavoriteModel

@interface SPFavoriteModel : NSObject
@property (nonatomic, assign) NSInteger recordId;
@property (nonatomic, copy) NSString *userId;
@property (nonatomic, assign) SPFavoriteTargetType targetType;
@property (nonatomic, copy) NSString *targetId;
@property (nonatomic, assign) double createdAt;
@end

#pragma mark - SPPlayHistoryModel

@interface SPPlayHistoryModel : NSObject
@property (nonatomic, assign) NSInteger recordId;
@property (nonatomic, copy) NSString *userId;
@property (nonatomic, copy) NSString *songId;
@property (nonatomic, assign) double playedAt;
@property (nonatomic, assign) NSInteger playCount;
/// 内存关联歌曲元数据
@property (nonatomic, strong, nullable) SPSongModel *song;
@end

#pragma mark - SPLyricLine & SPLyricModel

@interface SPLyricLine : NSObject
@property (nonatomic, assign) NSTimeInterval time;
@property (nonatomic, copy) NSString *text;
@end

@interface SPLyricModel : NSObject
@property (nonatomic, copy) NSString *songId;
@property (nonatomic, copy) NSArray<SPLyricLine *> *lines;
@property (nonatomic, assign) BOOL isSynced;
@property (nonatomic, copy, nullable) NSString *sourceName;

/// 解析标准 LRC 文本（支持 [mm:ss.xx] / [mm:ss.xxx] / 多时间标签）
+ (instancetype)lyricModelWithSongId:(NSString *)songId lrcString:(nullable NSString *)lrcString sourceName:(nullable NSString *)sourceName;

/// 二分查找当前时间对应的歌词行索引（无匹配返回 NSNotFound）
- (NSInteger)lineIndexForTime:(NSTimeInterval)time;
@end

NS_ASSUME_NONNULL_END
