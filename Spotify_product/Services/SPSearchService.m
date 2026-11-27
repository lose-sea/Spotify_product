//
//  SPSearchService.m
//  Spotify_MusicPlayer
//

#import "SPSearchService.h"
#import "SPNetworkManager.h"

@implementation SPSearchResultBundle
- (instancetype)init {
    self = [super init];
    if (self) {
        _songs = @[];
        _albums = @[];
        _artists = @[];
        _playlists = @[];
    }
    return self;
}
@end

@interface SPSearchService ()
@property (nonatomic, strong, nullable) NSURLSessionDataTask *activeTask;
@end

@implementation SPSearchService

+ (instancetype)sharedService {
    static SPSearchService *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPSearchService alloc] init];
    });
    return instance;
}

- (void)cancelCurrentSearch {
    if (self.activeTask) {
        [self.activeTask cancel];
        self.activeTask = nil;
    }
}

- (void)searchKeyword:(NSString *)keyword
             category:(SPSearchCategoryType)category
           completion:(void (^)(SPSearchResultBundle * _Nullable, NSError * _Nullable))completion {
    [self cancelCurrentSearch];
    NSString *trimmed = [keyword stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        if (completion) completion([[SPSearchResultBundle alloc] init], nil);
        return;
    }

    NSInteger neteaseType = 1;
    switch (category) {
        case SPSearchCategoryTypeSongs:     neteaseType = 1; break;
        case SPSearchCategoryTypeAlbums:    neteaseType = 10; break;
        case SPSearchCategoryTypeArtists:   neteaseType = 100; break;
        case SPSearchCategoryTypePlaylists: neteaseType = 1000; break;
    }

    __weak typeof(self) weakSelf = self;
    self.activeTask = [[SPNetworkManager sharedManager] GETNetease:@"/search"
                                                        parameters:@{@"keywords": trimmed, @"type": @(neteaseType), @"limit": @25}
                                                        completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (!error && [responseObject isKindOfClass:[NSDictionary class]]) {
            NSDictionary *result = [responseObject[@"result"] isKindOfClass:[NSDictionary class]] ? responseObject[@"result"] : nil;
            SPSearchResultBundle *bundle = [[SPSearchResultBundle alloc] init];
            bundle.source = SPDataSourceTypeNetease;

            if (category == SPSearchCategoryTypeSongs && [result[@"songs"] isKindOfClass:[NSArray class]]) {
                NSMutableArray<SPSongModel *> *arr = [NSMutableArray array];
                NSMutableArray<NSString *> *idList = [NSMutableArray array];
                for (NSDictionary *d in result[@"songs"]) {
                    SPSongModel *s = [SPSongModel songFromNeteaseDict:d];
                    if (s) {
                        [arr addObject:s];
                        NSString *nid = [s neteaseNumericId];
                        if (nid) [idList addObject:nid];
                    }
                }
                bundle.songs = [arr copy];
                // 补齐封面（陷阱 5：/search 歌曲有时缺清晰封面，批量请求 /song/detail）
                if (idList.count > 0) {
                    NSString *idsStr = [[idList subarrayWithRange:NSMakeRange(0, MIN(idList.count, 20))] componentsJoinedByString:@","];
                    [[SPNetworkManager sharedManager] GETNetease:@"/song/detail"
                                                      parameters:@{@"ids": idsStr}
                                                      completion:^(id  _Nullable detailResp, NSError * _Nullable detailErr) {
                        if (!detailErr && [detailResp isKindOfClass:[NSDictionary class]] && [detailResp[@"songs"] isKindOfClass:[NSArray class]]) {
                            NSMutableDictionary<NSString *, NSString *> *coverMap = [NSMutableDictionary dictionary];
                            for (NSDictionary *sd in detailResp[@"songs"]) {
                                SPSongModel *fullSong = [SPSongModel songFromNeteaseDict:sd];
                                if (fullSong.songId && fullSong.coverURL.length > 0) {
                                    coverMap[fullSong.songId] = fullSong.coverURL;
                                }
                            }
                            for (SPSongModel *s in bundle.songs) {
                                if (coverMap[s.songId].length > 0) {
                                    s.coverURL = coverMap[s.songId];
                                }
                            }
                        }
                        if (completion) completion(bundle, nil);
                    }];
                    return;
                }
            } else if (category == SPSearchCategoryTypeAlbums && [result[@"albums"] isKindOfClass:[NSArray class]]) {
                NSMutableArray *arr = [NSMutableArray array];
                for (NSDictionary *d in result[@"albums"]) {
                    SPAlbumModel *a = [SPAlbumModel albumFromNeteaseDict:d];
                    if (a) [arr addObject:a];
                }
                bundle.albums = [arr copy];
            } else if (category == SPSearchCategoryTypeArtists && [result[@"artists"] isKindOfClass:[NSArray class]]) {
                NSMutableArray *arr = [NSMutableArray array];
                for (NSDictionary *d in result[@"artists"]) {
                    SPArtistModel *a = [SPArtistModel artistFromNeteaseDict:d];
                    if (a) [arr addObject:a];
                }
                bundle.artists = [arr copy];
            } else if (category == SPSearchCategoryTypePlaylists && [result[@"playlists"] isKindOfClass:[NSArray class]]) {
                NSMutableArray *arr = [NSMutableArray array];
                for (NSDictionary *d in result[@"playlists"]) {
                    SPPlaylistModel *p = [SPPlaylistModel playlistFromNeteaseDict:d];
                    if (p) [arr addObject:p];
                }
                bundle.playlists = [arr copy];
            }

            if (completion) completion(bundle, nil);
            return;
        }

        // 本地服务未启动 -> 自动兜底 iTunes Search API
        [weakSelf searchITunesFallbackWithKeyword:trimmed category:category originalError:error completion:completion];
    }];
}

- (void)searchITunesFallbackWithKeyword:(NSString *)keyword
                               category:(SPSearchCategoryType)category
                          originalError:(NSError *)originalError
                             completion:(void (^)(SPSearchResultBundle * _Nullable, NSError * _Nullable))completion {
    NSString *entity = @"song";
    if (category == SPSearchCategoryTypeAlbums) entity = @"album";
    else if (category == SPSearchCategoryTypeArtists) entity = @"musicArtist";

    self.activeTask = [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://itunes.apple.com/search"
                                                            parameters:@{@"term": keyword, @"entity": entity, @"limit": @25, @"country": @"us"}
                                                            completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (error || ![responseObject isKindOfClass:[NSDictionary class]]) {
            if (completion) completion(nil, error ?: originalError);
            return;
        }
        SPSearchResultBundle *bundle = [[SPSearchResultBundle alloc] init];
        bundle.source = SPDataSourceTypeITunes;
        NSArray *results = [responseObject[@"results"] isKindOfClass:[NSArray class]] ? responseObject[@"results"] : @[];
        if (category == SPSearchCategoryTypeAlbums) {
            NSMutableArray *arr = [NSMutableArray array];
            for (NSDictionary *d in results) {
                SPAlbumModel *a = [SPAlbumModel albumFromITunesDict:d];
                if (a) [arr addObject:a];
            }
            bundle.albums = [arr copy];
        } else if (category == SPSearchCategoryTypeArtists) {
            NSMutableArray *arr = [NSMutableArray array];
            for (NSDictionary *d in results) {
                SPArtistModel *a = [SPArtistModel artistFromITunesDict:d];
                if (a) [arr addObject:a];
            }
            bundle.artists = [arr copy];
        } else {
            NSMutableArray *arr = [NSMutableArray array];
            for (NSDictionary *d in results) {
                SPSongModel *s = [SPSongModel songFromITunesDict:d];
                if (s) [arr addObject:s];
            }
            bundle.songs = [arr copy];
        }
        if (completion) completion(bundle, nil);
    }];
}

@end
