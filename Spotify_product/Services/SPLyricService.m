//
//  SPLyricService.m
//  Spotify_MusicPlayer
//

#import "SPLyricService.h"
#import "SPNetworkManager.h"

@interface SPLyricService ()
@property (nonatomic, strong) NSCache<NSString *, SPLyricModel *> *lyricCache;
@end

@implementation SPLyricService

+ (instancetype)sharedService {
    static SPLyricService *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPLyricService alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _lyricCache = [[NSCache alloc] init];
        _lyricCache.countLimit = 40;
    }
    return self;
}

- (void)fetchLyricForSong:(SPSongModel *)song completion:(void (^)(SPLyricModel *))completion {
    if (!song) {
        if (completion) completion([SPLyricModel lyricModelWithSongId:@"" lrcString:nil sourceName:nil]);
        return;
    }
    SPLyricModel *cached = [self.lyricCache objectForKey:song.songId];
    if (cached) {
        if (completion) completion(cached);
        return;
    }

    NSString *numId = [song neteaseNumericId];
    __weak typeof(self) weakSelf = self;
    if (numId.length > 0) {
        [[SPNetworkManager sharedManager] GETNetease:@"/lyric"
                                          parameters:@{@"id": numId}
                                          completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
            if (!error && [responseObject isKindOfClass:[NSDictionary class]]) {
                NSDictionary *lrc = [responseObject[@"lrc"] isKindOfClass:[NSDictionary class]] ? responseObject[@"lrc"] : nil;
                NSString *lyricText = [lrc[@"lyric"] isKindOfClass:[NSString class]] ? lrc[@"lyric"] : nil;
                if (lyricText.length > 0) {
                    SPLyricModel *model = [SPLyricModel lyricModelWithSongId:song.songId lrcString:lyricText sourceName:@"Netease"];
                    [weakSelf.lyricCache setObject:model forKey:song.songId];
                    if (completion) completion(model);
                    return;
                }
            }
            [weakSelf fetchLRCLIBFallbackForSong:song completion:completion];
        }];
    } else {
        [self fetchLRCLIBFallbackForSong:song completion:completion];
    }
}

- (void)fetchLRCLIBFallbackForSong:(SPSongModel *)song completion:(void (^)(SPLyricModel *))completion {
    __weak typeof(self) weakSelf = self;
    [[SPNetworkManager sharedManager] GETAbsoluteURL:@"https://lrclib.net/api/search"
                                          parameters:@{@"track_name": song.title ?: @"", @"artist_name": song.artistName ?: @""}
                                          completion:^(id  _Nullable responseObject, NSError * _Nullable error) {
        if (!error && [responseObject isKindOfClass:[NSArray class]]) {
            NSArray *list = (NSArray *)responseObject;
            for (NSDictionary *item in list) {
                if (![item isKindOfClass:[NSDictionary class]]) continue;
                NSString *synced = [item[@"syncedLyrics"] isKindOfClass:[NSString class]] ? item[@"syncedLyrics"] : nil;
                NSString *plain = [item[@"plainLyrics"] isKindOfClass:[NSString class]] ? item[@"plainLyrics"] : nil;
                NSString *chosen = synced.length > 0 ? synced : plain;
                if (chosen.length > 0) {
                    SPLyricModel *model = [SPLyricModel lyricModelWithSongId:song.songId lrcString:chosen sourceName:@"LRCLIB"];
                    [weakSelf.lyricCache setObject:model forKey:song.songId];
                    if (completion) completion(model);
                    return;
                }
            }
        }
        SPLyricModel *empty = [SPLyricModel lyricModelWithSongId:song.songId lrcString:nil sourceName:nil];
        if (completion) completion(empty);
    }];
}

@end
