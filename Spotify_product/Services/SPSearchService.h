//
//  SPSearchService.h
//  Spotify_MusicPlayer
//
//  搜索服务：支持歌曲(1) / 专辑(10) / 歌手(100) / 歌单(1000)，
//  本地网易云不可达时自动显式切换 iTunes Search API 兜底，支持取消旧请求。
//

#import <Foundation/Foundation.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SPSearchCategoryType) {
    SPSearchCategoryTypeSongs     = 0,
    SPSearchCategoryTypeAlbums    = 1,
    SPSearchCategoryTypeArtists   = 2,
    SPSearchCategoryTypePlaylists = 3,
};

@interface SPSearchResultBundle : NSObject
@property (nonatomic, copy) NSArray<SPSongModel *> *songs;
@property (nonatomic, copy) NSArray<SPAlbumModel *> *albums;
@property (nonatomic, copy) NSArray<SPArtistModel *> *artists;
@property (nonatomic, copy) NSArray<SPPlaylistModel *> *playlists;
@property (nonatomic, assign) SPDataSourceType source;
@end

@interface SPSearchService : NSObject

+ (instancetype)sharedService;

/// 执行搜索（每次调用前自动取消上一次未完成的搜索任务）
- (void)searchKeyword:(NSString *)keyword
             category:(SPSearchCategoryType)category
           completion:(void (^)(SPSearchResultBundle * _Nullable bundle, NSError * _Nullable error))completion;

/// 取消当前进行中的搜索请求
- (void)cancelCurrentSearch;

@end

NS_ASSUME_NONNULL_END
