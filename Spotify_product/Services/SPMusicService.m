//
//  SPMusicService.m
//  Spotify_MusicPlayer
//

#import "SPMusicService.h"
#import "SPNetworkManager.h"

@interface SPAudioURLCacheEntry : NSObject
@property (nonatomic, copy) NSString *url;
@property (nonatomic, assign) SPSongPlayability playability;
@property (nonatomic, copy) NSString *sourceHint;
@property (nonatomic, assign) NSTimeInterval expiresAt;
@end

@implementation SPAudioURLCacheEntry
@end

@interface SPMusicService ()
@property (nonatomic, strong) NSMutableDictionary<NSString *, SPAudioURLCacheEntry *> *urlCache;
@end

@implementation SPMusicService

+ (instancetype)sharedService {
    static SPMusicService *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPMusicService alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _urlCache = [NSMutableDictionary dictionary];
    }
    return self;
}

- (void)clearAudioURLCache {
    [self.urlCache removeAllObjects];
}

#pragma mark - 推荐歌单 / 推荐新歌 / 热门歌手 / 最新专辑

- (void)fetchPersonalizedPlaylistsWithLimit:(NSInteger)limit
                                 completion:(void (^)(NSArray<SPPlaylistModel *> *, SPDataSourceType, NSError * _Nullable))completion {
    [[SPNetworkManager sharedManager] GETNetease:@"/personalized"
                                      parameters:@{@"limit": @(limit > 0 ? limit : 12)}
                                      completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (!error && [responseObject isKindOfClass:[NSDictionary class]]) {
            NSArray *result = responseObject[@"result"];
            NSMutableArray<SPPlaylistModel *> *playlists = [NSMutableArray array];
            if ([result isKindOfClass:[NSArray class]]) {
                for (NSDictionary *dict in result) {
                    SPPlaylistModel *pl = [SPPlaylistModel playlistFromNeteaseDict:dict];
                    if (pl && pl.coverURL.length > 0) [playlists addObject:pl];
                }
            }
            if (playlists.count > 0) {
                if (completion) completion([playlists copy], SPDataSourceTypeNetease, nil);
                return;
            }
        }
        // 本地网易云未启动时，兜底 iTunes 精选合辑（保证首页快捷卡片与精选歌单均有真实高清封面）
        [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://itunes.apple.com/search"
                                              parameters:@{@"term": @"华语精选", @"entity": @"album", @"limit": @(limit > 0 ? limit : 14), @"country": @"us"}
                                              completion:^(id  _Nullable itResp, NSError * _Nullable itErr) {
            NSMutableArray<SPPlaylistModel *> *playlists = [NSMutableArray array];
            if ([itResp isKindOfClass:[NSDictionary class]] && [itResp[@"results"] isKindOfClass:[NSArray class]]) {
                for (NSDictionary *d in itResp[@"results"]) {
                    NSString *cid = [d[@"collectionId"] respondsToSelector:@selector(stringValue)] ? [d[@"collectionId"] stringValue] : @"";
                    NSString *name = [d[@"collectionName"] isKindOfClass:[NSString class]] ? d[@"collectionName"] : @"";
                    NSString *art = [d[@"artworkUrl100"] isKindOfClass:[NSString class]] ? d[@"artworkUrl100"] : @"";
                    if (cid.length == 0 || name.length == 0 || art.length == 0) continue;
                    SPPlaylistModel *pl = [[SPPlaylistModel alloc] init];
                    pl.playlistId = [NSString stringWithFormat:@"it_%@", cid];
                    pl.name = name;
                    pl.coverURL = art;
                    pl.creatorName = [d[@"artistName"] isKindOfClass:[NSString class]] ? d[@"artistName"] : @"iTunes 精选";
                    pl.songCount = [d[@"trackCount"] integerValue];
                    [playlists addObject:pl];
                }
            }
            if (completion) completion([playlists copy], SPDataSourceTypeITunes, playlists.count > 0 ? nil : (itErr ?: error));
        }];
    }];
}

- (void)fetchRecommendedNewSongsWithLimit:(NSInteger)limit
                               completion:(void (^)(NSArray<SPSongModel *> *, SPDataSourceType, NSError * _Nullable))completion {
    [[SPNetworkManager sharedManager] GETNetease:@"/personalized/newsong"
                                      parameters:@{@"limit": @(limit > 0 ? limit : 12)}
                                      completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (!error && [responseObject isKindOfClass:[NSDictionary class]]) {
            NSArray *result = responseObject[@"result"];
            NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
            if ([result isKindOfClass:[NSArray class]]) {
                for (NSDictionary *dict in result) {
                    SPSongModel *song = [SPSongModel songFromNeteaseDict:dict];
                    if (song) [songs addObject:song];
                }
            }
            if (songs.count > 0) {
                if (completion) completion([songs copy], SPDataSourceTypeNetease, nil);
                return;
            }
        }
        [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://itunes.apple.com/search"
                                              parameters:@{@"term": @"华语流行", @"entity": @"song", @"limit": @(limit > 0 ? limit : 12), @"country": @"us"}
                                              completion:^(id  _Nullable itResp, NSError * _Nullable itErr) {
            NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
            if ([itResp isKindOfClass:[NSDictionary class]] && [itResp[@"results"] isKindOfClass:[NSArray class]]) {
                for (NSDictionary *d in itResp[@"results"]) {
                    SPSongModel *s = [SPSongModel songFromITunesDict:d];
                    if (s) [songs addObject:s];
                }
            }
            if (completion) completion([songs copy], SPDataSourceTypeITunes, songs.count > 0 ? nil : (itErr ?: error));
        }];
    }];
}

- (void)fetchTopArtistsWithLimit:(NSInteger)limit
                      completion:(void (^)(NSArray<SPArtistModel *> *, SPDataSourceType, NSError * _Nullable))completion {
    [[SPNetworkManager sharedManager] GETNetease:@"/top/artists"
                                      parameters:@{@"limit": @(limit > 0 ? limit : 12)}
                                      completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (!error && [responseObject isKindOfClass:[NSDictionary class]]) {
            NSArray *arr = responseObject[@"artists"];
            NSMutableArray<SPArtistModel *> *artists = [NSMutableArray array];
            if ([arr isKindOfClass:[NSArray class]]) {
                for (NSDictionary *d in arr) {
                    SPArtistModel *ar = [SPArtistModel artistFromNeteaseDict:d];
                    if (ar && ar.avatarURL.length > 0) [artists addObject:ar];
                }
            }
            if (artists.count > 0) {
                if (completion) completion([artists copy], SPDataSourceTypeNetease, nil);
                return;
            }
        }
        // 本地网易云未启动时，兜底 iTunes 华语热门艺人（按艺人去重并取真实高清封面作为肖像）
        [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://itunes.apple.com/search"
                                              parameters:@{@"term": @"华语流行", @"entity": @"song", @"limit": @40, @"country": @"us"}
                                              completion:^(id  _Nullable itResp, NSError * _Nullable itErr) {
            NSMutableArray<SPArtistModel *> *artists = [NSMutableArray array];
            NSMutableSet<NSString *> *seenNames = [NSMutableSet set];
            NSInteger targetLimit = limit > 0 ? limit : 12;
            if ([itResp isKindOfClass:[NSDictionary class]] && [itResp[@"results"] isKindOfClass:[NSArray class]]) {
                for (NSDictionary *d in itResp[@"results"]) {
                    NSString *name = [d[@"artistName"] isKindOfClass:[NSString class]] ? d[@"artistName"] : @"";
                    NSString *aid = [d[@"artistId"] respondsToSelector:@selector(stringValue)] ? [d[@"artistId"] stringValue] : @"";
                    NSString *art = [d[@"artworkUrl100"] isKindOfClass:[NSString class]] ? d[@"artworkUrl100"] : @"";
                    if (name.length == 0 || aid.length == 0 || art.length == 0 || [seenNames containsObject:name]) continue;
                    [seenNames addObject:name];
                    SPArtistModel *ar = [[SPArtistModel alloc] init];
                    ar.artistId = [NSString stringWithFormat:@"it_%@", aid];
                    ar.name = name;
                    ar.avatarURL = art;
                    [artists addObject:ar];
                    if ((NSInteger)artists.count >= targetLimit) break;
                }
            }
            if (completion) completion([artists copy], SPDataSourceTypeITunes, artists.count > 0 ? nil : (itErr ?: error));
        }];
    }];
}

- (void)fetchNewestAlbumsWithLimit:(NSInteger)limit
                        completion:(void (^)(NSArray<SPAlbumModel *> *, SPDataSourceType, NSError * _Nullable))completion {
    [[SPNetworkManager sharedManager] GETNetease:@"/album/newest"
                                      parameters:nil
                                      completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (!error && [responseObject isKindOfClass:[NSDictionary class]]) {
            NSArray *arr = responseObject[@"albums"];
            NSMutableArray<SPAlbumModel *> *albums = [NSMutableArray array];
            if ([arr isKindOfClass:[NSArray class]]) {
                NSInteger count = MIN((NSInteger)arr.count, limit > 0 ? limit : 10);
                for (NSInteger i = 0; i < count; i++) {
                    SPAlbumModel *al = [SPAlbumModel albumFromNeteaseDict:arr[i]];
                    if (al && al.coverURL.length > 0) [albums addObject:al];
                }
            }
            if (albums.count > 0) {
                if (completion) completion([albums copy], SPDataSourceTypeNetease, nil);
                return;
            }
        }
        [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://itunes.apple.com/search"
                                              parameters:@{@"term": @"Mandopop", @"entity": @"album", @"limit": @(limit > 0 ? limit : 10), @"country": @"us"}
                                              completion:^(id  _Nullable itResp, NSError * _Nullable itErr) {
            NSMutableArray<SPAlbumModel *> *albums = [NSMutableArray array];
            if ([itResp isKindOfClass:[NSDictionary class]] && [itResp[@"results"] isKindOfClass:[NSArray class]]) {
                for (NSDictionary *d in itResp[@"results"]) {
                    SPAlbumModel *al = [SPAlbumModel albumFromITunesDict:d];
                    if (al) [albums addObject:al];
                }
            }
            if (completion) completion([albums copy], SPDataSourceTypeITunes, albums.count > 0 ? nil : (itErr ?: error));
        }];
    }];
}

- (void)fetchTopPlaylistsWithLimit:(NSInteger)limit
                        completion:(void (^)(NSArray<SPPlaylistModel *> *, SPDataSourceType, NSError * _Nullable))completion {
    [[SPNetworkManager sharedManager] GETNetease:@"/toplist"
                                      parameters:nil
                                      completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (!error && [responseObject isKindOfClass:[NSDictionary class]]) {
            NSArray *list = responseObject[@"list"];
            NSMutableArray<SPPlaylistModel *> *playlists = [NSMutableArray array];
            if ([list isKindOfClass:[NSArray class]]) {
                NSInteger count = MIN((NSInteger)list.count, limit > 0 ? limit : 10);
                for (NSInteger i = 0; i < count; i++) {
                    SPPlaylistModel *pl = [SPPlaylistModel playlistFromNeteaseDict:list[i]];
                    if (pl) [playlists addObject:pl];
                }
            }
            if (playlists.count > 0) {
                if (completion) completion([playlists copy], SPDataSourceTypeNetease, nil);
                return;
            }
        }
        if (completion) completion(@[], SPDataSourceTypeMock, error);
    }];
}

#pragma mark - 歌单 / 专辑 / 歌手详情

- (void)fetchPlaylistDetailWithId:(NSString *)playlistId
                       completion:(void (^)(SPPlaylistModel * _Nullable, NSArray<SPSongModel *> *, NSError * _Nullable))completion {
    if ([playlistId hasPrefix:@"it_"]) {
        NSString *cid = [playlistId substringFromIndex:3];
        [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://itunes.apple.com/lookup"
                                              parameters:@{@"id": cid, @"entity": @"song", @"country": @"us"}
                                              completion:^(id  _Nullable resp, NSError * _Nullable err) {
            NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
            if ([resp isKindOfClass:[NSDictionary class]] && [resp[@"results"] isKindOfClass:[NSArray class]]) {
                for (NSDictionary *d in resp[@"results"]) {
                    if ([d[@"wrapperType"] isEqualToString:@"track"]) {
                        SPSongModel *s = [SPSongModel songFromITunesDict:d];
                        if (s) [songs addObject:s];
                    }
                }
            }
            if (completion) completion(nil, [songs copy], err);
        }];
        return;
    }
    NSString *numId = [playlistId hasPrefix:@"ne_"] ? [playlistId substringFromIndex:3] : playlistId;
    [[SPNetworkManager sharedManager] GETNetease:@"/playlist/detail"
                                      parameters:@{@"id": numId ?: @""}
                                      completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        SPPlaylistModel *pl = nil;
        if ([responseObject isKindOfClass:[NSDictionary class]] && [responseObject[@"playlist"] isKindOfClass:[NSDictionary class]]) {
            pl = [SPPlaylistModel playlistFromNeteaseDict:responseObject[@"playlist"]];
        }
        [[SPNetworkManager sharedManager] GETNetease:@"/playlist/track/all"
                                          parameters:@{@"id": numId ?: @"", @"limit": @30, @"offset": @0}
                                          completion:^(id  _Nullable tracksResp, NSError * _Nullable tracksErr) {
            NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
            if ([tracksResp isKindOfClass:[NSDictionary class]] && [tracksResp[@"songs"] isKindOfClass:[NSArray class]]) {
                for (NSDictionary *d in tracksResp[@"songs"]) {
                    SPSongModel *s = [SPSongModel songFromNeteaseDict:d];
                    if (s) [songs addObject:s];
                }
            }
            if (completion) completion(pl, [songs copy], tracksErr ?: error);
        }];
    }];
}

- (void)fetchAlbumDetailWithId:(NSString *)albumId
                    completion:(void (^)(SPAlbumModel * _Nullable, NSArray<SPSongModel *> *, NSError * _Nullable))completion {
    if ([albumId hasPrefix:@"it_"]) {
        NSString *cid = [albumId substringFromIndex:3];
        [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://itunes.apple.com/lookup"
                                              parameters:@{@"id": cid, @"entity": @"song", @"country": @"us"}
                                              completion:^(id  _Nullable resp, NSError * _Nullable err) {
            NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
            if ([resp isKindOfClass:[NSDictionary class]] && [resp[@"results"] isKindOfClass:[NSArray class]]) {
                for (NSDictionary *d in resp[@"results"]) {
                    if ([d[@"wrapperType"] isEqualToString:@"track"]) {
                        SPSongModel *s = [SPSongModel songFromITunesDict:d];
                        if (s) [songs addObject:s];
                    }
                }
            }
            if (completion) completion(nil, [songs copy], err);
        }];
        return;
    }
    NSString *numId = [albumId hasPrefix:@"ne_"] ? [albumId substringFromIndex:3] : albumId;
    [[SPNetworkManager sharedManager] GETNetease:@"/album"
                                      parameters:@{@"id": numId ?: @""}
                                      completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (error || ![responseObject isKindOfClass:[NSDictionary class]]) {
            if (completion) completion(nil, @[], error);
            return;
        }
        SPAlbumModel *album = [SPAlbumModel albumFromNeteaseDict:responseObject[@"album"]];
        NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
        if ([responseObject[@"songs"] isKindOfClass:[NSArray class]]) {
            for (NSDictionary *d in responseObject[@"songs"]) {
                SPSongModel *s = [SPSongModel songFromNeteaseDict:d];
                if (s) {
                    if (s.coverURL.length == 0) s.coverURL = album.coverURL;
                    [songs addObject:s];
                }
            }
        }
        if (completion) completion(album, [songs copy], nil);
    }];
}

- (void)fetchArtistDetailWithId:(NSString *)artistId
                     completion:(void (^)(SPArtistModel * _Nullable, NSArray<SPSongModel *> *, NSError * _Nullable))completion {
    if ([artistId hasPrefix:@"it_"]) {
        NSString *aid = [artistId substringFromIndex:3];
        [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://itunes.apple.com/lookup"
                                              parameters:@{@"id": aid, @"entity": @"song", @"limit": @20, @"country": @"us"}
                                              completion:^(id  _Nullable resp, NSError * _Nullable err) {
            NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
            if ([resp isKindOfClass:[NSDictionary class]] && [resp[@"results"] isKindOfClass:[NSArray class]]) {
                for (NSDictionary *d in resp[@"results"]) {
                    if ([d[@"wrapperType"] isEqualToString:@"track"]) {
                        SPSongModel *s = [SPSongModel songFromITunesDict:d];
                        if (s) [songs addObject:s];
                    }
                }
            }
            if (completion) completion(nil, [songs copy], err);
        }];
        return;
    }
    NSString *numId = [artistId hasPrefix:@"ne_"] ? [artistId substringFromIndex:3] : artistId;
    [[SPNetworkManager sharedManager] GETNetease:@"/artists"
                                      parameters:@{@"id": numId ?: @""}
                                      completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (error || ![responseObject isKindOfClass:[NSDictionary class]]) {
            if (completion) completion(nil, @[], error);
            return;
        }
        SPArtistModel *artist = [SPArtistModel artistFromNeteaseDict:responseObject[@"artist"]];
        NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
        if ([responseObject[@"hotSongs"] isKindOfClass:[NSArray class]]) {
            for (NSDictionary *d in responseObject[@"hotSongs"]) {
                SPSongModel *s = [SPSongModel songFromNeteaseDict:d];
                if (s) [songs addObject:s];
            }
        }
        if (completion) completion(artist, [songs copy], nil);
    }];
}

#pragma mark - 音频直链获取

- (void)fetchAudioURLForSong:(SPSongModel *)song
                  completion:(void (^)(NSString * _Nullable, SPSongPlayability, NSString * _Nullable))completion {
    if (!song) {
        if (completion) completion(nil, SPSongPlayabilityUnavailable, nil);
        return;
    }

    if (song.source == SPDataSourceTypeITunes && song.ephemeralAudioURL.length > 0) {
        NSString *httpsURL = [SPNetworkManager upgradedHTTPSURLString:song.ephemeralAudioURL];
        if (completion) completion(httpsURL, SPSongPlayabilityTrial, @"iTunes 30s 试听");
        return;
    }

    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    SPAudioURLCacheEntry *cached = self.urlCache[song.songId];
    if (cached && cached.expiresAt > now && cached.url.length > 0) {
        if (completion) completion(cached.url, cached.playability, cached.sourceHint);
        return;
    }

    NSString *numId = [song neteaseNumericId];
    if (numId.length > 0) {
        __weak typeof(self) weakSelf = self;
        [[SPNetworkManager sharedManager] GETNetease:@"/song/url"
                                          parameters:@{@"id": numId}
                                          completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
            if (!error && [responseObject isKindOfClass:[NSDictionary class]]) {
                NSArray *dataArr = responseObject[@"data"];
                if ([dataArr isKindOfClass:[NSArray class]] && dataArr.count > 0 && [dataArr.firstObject isKindOfClass:[NSDictionary class]]) {
                    NSDictionary *item = dataArr.firstObject;
                    NSString *rawURL = [item[@"url"] isKindOfClass:[NSString class]] ? item[@"url"] : nil;
                    if (rawURL.length > 0) {
                        NSString *httpsURL = [SPNetworkManager upgradedHTTPSURLString:rawURL];
                        BOOL isTrial = (item[@"freeTrialInfo"] != nil && ![item[@"freeTrialInfo"] isKindOfClass:[NSNull class]]);
                        SPSongPlayability playability = isTrial ? SPSongPlayabilityTrial : SPSongPlayabilityFull;
                        NSString *hint = isTrial ? @"试听 45s" : @"完整 320kbps";

                        SPAudioURLCacheEntry *entry = [[SPAudioURLCacheEntry alloc] init];
                        entry.url = httpsURL;
                        entry.playability = playability;
                        entry.sourceHint = hint;
                        entry.expiresAt = [[NSDate date] timeIntervalSince1970] + 600.0;
                        weakSelf.urlCache[song.songId] = entry;

                        if (completion) completion(httpsURL, playability, hint);
                        return;
                    }
                }
            }
            [weakSelf fetchITunesFallbackAudioForSong:song completion:completion];
        }];
    } else {
        [self fetchITunesFallbackAudioForSong:song completion:completion];
    }
}

- (void)fetchITunesFallbackAudioForSong:(SPSongModel *)song
                             completion:(void (^)(NSString * _Nullable, SPSongPlayability, NSString * _Nullable))completion {
    NSString *term = [NSString stringWithFormat:@"%@ %@", song.title ?: @"", song.artistName ?: @""];
    __weak typeof(self) weakSelf = self;
    [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://itunes.apple.com/search"
                                          parameters:@{@"term": term, @"entity": @"song", @"limit": @3, @"country": @"us"}
                                          completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (!error && [responseObject isKindOfClass:[NSDictionary class]] && [responseObject[@"results"] isKindOfClass:[NSArray class]]) {
            for (NSDictionary *d in responseObject[@"results"]) {
                NSString *preview = [d[@"previewUrl"] isKindOfClass:[NSString class]] ? d[@"previewUrl"] : nil;
                if (preview.length > 0) {
                    NSString *httpsURL = [SPNetworkManager upgradedHTTPSURLString:preview];
                    SPAudioURLCacheEntry *entry = [[SPAudioURLCacheEntry alloc] init];
                    entry.url = httpsURL;
                    entry.playability = SPSongPlayabilityTrial;
                    entry.sourceHint = @"iTunes 30s 试听";
                    entry.expiresAt = [[NSDate date] timeIntervalSince1970] + 600.0;
                    weakSelf.urlCache[song.songId] = entry;
                    if (completion) completion(httpsURL, SPSongPlayabilityTrial, @"iTunes 30s 试听");
                    return;
                }
            }
        }
        if (completion) completion(nil, SPSongPlayabilityUnavailable, @"暂无版权，无法播放");
    }];
}

@end
