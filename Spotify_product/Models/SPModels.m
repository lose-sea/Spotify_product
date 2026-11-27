//
//  SPModels.m
//  Spotify_MusicPlayer
//

#import "SPModels.h"

static NSString *SPStringFromValue(id value) {
    if ([value isKindOfClass:[NSString class]]) {
        return (NSString *)value;
    }
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value stringValue];
    }
    return @"";
}

@implementation SPUserModel
@end

@implementation SPSongModel

+ (nullable instancetype)songFromNeteaseDict:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    // 兼容 /personalized/newsong 的嵌套 song 字段
    NSDictionary *sourceDict = dict;
    NSString *outerPic = SPStringFromValue(dict[@"picUrl"]);
    if ([dict[@"song"] isKindOfClass:[NSDictionary class]]) {
        sourceDict = dict[@"song"];
    }

    NSString *rawId = SPStringFromValue(sourceDict[@"id"]);
    if (rawId.length == 0) return nil;

    SPSongModel *song = [[SPSongModel alloc] init];
    song.songId = [NSString stringWithFormat:@"ne_%@", rawId];
    song.title = SPStringFromValue(sourceDict[@"name"]);
    song.source = SPDataSourceTypeNetease;
    song.playability = SPSongPlayabilityFull;
    song.updatedAt = [[NSDate date] timeIntervalSince1970];

    // 艺人数组（兼容 ar / artists）
    NSArray *artists = [sourceDict[@"ar"] isKindOfClass:[NSArray class]] ? sourceDict[@"ar"] :
                       ([sourceDict[@"artists"] isKindOfClass:[NSArray class]] ? sourceDict[@"artists"] : nil);
    if (artists.count > 0) {
        NSMutableArray<NSString *> *names = [NSMutableArray array];
        for (NSDictionary *ar in artists) {
            if (![ar isKindOfClass:[NSDictionary class]]) continue;
            NSString *name = SPStringFromValue(ar[@"name"]);
            if (name.length > 0) [names addObject:name];
            if (song.artistId.length == 0) {
                NSString *aid = SPStringFromValue(ar[@"id"]);
                if (aid.length > 0) song.artistId = [NSString stringWithFormat:@"ne_%@", aid];
            }
        }
        song.artistName = [names componentsJoinedByString:@", "];
    }
    if (song.artistName.length == 0) song.artistName = @"未知艺人";

    // 专辑信息（兼容 al / album）
    NSDictionary *album = [sourceDict[@"al"] isKindOfClass:[NSDictionary class]] ? sourceDict[@"al"] :
                          ([sourceDict[@"album"] isKindOfClass:[NSDictionary class]] ? sourceDict[@"album"] : nil);
    if (album) {
        NSString *alId = SPStringFromValue(album[@"id"]);
        if (alId.length > 0) song.albumId = [NSString stringWithFormat:@"ne_%@", alId];
        song.albumName = SPStringFromValue(album[@"name"]);
        NSString *pic = SPStringFromValue(album[@"picUrl"]);
        if (pic.length > 0) song.coverURL = pic;
    }
    if (song.coverURL.length == 0 && outerPic.length > 0) {
        song.coverURL = outerPic;
    }

    // 时长（毫秒 -> 秒，兼容 dt / duration）
    double ms = [sourceDict[@"dt"] doubleValue];
    if (ms <= 0) ms = [sourceDict[@"duration"] doubleValue];
    song.duration = ms > 0 ? (ms / 1000.0) : 0;

    return song;
}

+ (nullable instancetype)songFromITunesDict:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *trackId = SPStringFromValue(dict[@"trackId"]);
    if (trackId.length == 0) return nil;

    SPSongModel *song = [[SPSongModel alloc] init];
    song.songId = [NSString stringWithFormat:@"it_%@", trackId];
    song.title = SPStringFromValue(dict[@"trackName"]);
    song.artistName = SPStringFromValue(dict[@"artistName"]);
    if (song.artistName.length == 0) song.artistName = @"Unknown Artist";
    NSString *aid = SPStringFromValue(dict[@"artistId"]);
    if (aid.length > 0) song.artistId = [NSString stringWithFormat:@"it_%@", aid];
    NSString *cid = SPStringFromValue(dict[@"collectionId"]);
    if (cid.length > 0) song.albumId = [NSString stringWithFormat:@"it_%@", cid];
    song.albumName = SPStringFromValue(dict[@"collectionName"]);
    song.coverURL = SPStringFromValue(dict[@"artworkUrl100"]);
    song.duration = [dict[@"trackTimeMillis"] doubleValue] / 1000.0;
    song.source = SPDataSourceTypeITunes;
    NSString *preview = SPStringFromValue(dict[@"previewUrl"]);
    song.ephemeralAudioURL = preview.length > 0 ? preview : nil;
    song.playability = preview.length > 0 ? SPSongPlayabilityTrial : SPSongPlayabilityUnavailable;
    song.updatedAt = [[NSDate date] timeIntervalSince1970];
    return song;
}

- (nullable NSString *)neteaseNumericId {
    if ([self.songId hasPrefix:@"ne_"]) {
        return [self.songId substringFromIndex:3];
    }
    return nil;
}

@end

@implementation SPAlbumModel

+ (nullable instancetype)albumFromNeteaseDict:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *rawId = SPStringFromValue(dict[@"id"]);
    if (rawId.length == 0) return nil;

    SPAlbumModel *album = [[SPAlbumModel alloc] init];
    album.albumId = [NSString stringWithFormat:@"ne_%@", rawId];
    album.name = SPStringFromValue(dict[@"name"]);
    album.coverURL = SPStringFromValue(dict[@"picUrl"]);
    if (album.coverURL.length == 0) album.coverURL = SPStringFromValue(dict[@"blurPicUrl"]);
    album.publishTime = [dict[@"publishTime"] doubleValue] / 1000.0;
    album.trackCount = [dict[@"size"] integerValue];
    album.summary = SPStringFromValue(dict[@"description"]);

    NSDictionary *artist = [dict[@"artist"] isKindOfClass:[NSDictionary class]] ? dict[@"artist"] : nil;
    if (artist) {
        NSString *aid = SPStringFromValue(artist[@"id"]);
        if (aid.length > 0) album.artistId = [NSString stringWithFormat:@"ne_%@", aid];
        album.artistName = SPStringFromValue(artist[@"name"]);
    }
    if (album.artistName.length == 0) album.artistName = @"群星";
    return album;
}

+ (nullable instancetype)albumFromITunesDict:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *cid = SPStringFromValue(dict[@"collectionId"]);
    if (cid.length == 0) return nil;

    SPAlbumModel *album = [[SPAlbumModel alloc] init];
    album.albumId = [NSString stringWithFormat:@"it_%@", cid];
    album.name = SPStringFromValue(dict[@"collectionName"]);
    album.artistName = SPStringFromValue(dict[@"artistName"]);
    NSString *aid = SPStringFromValue(dict[@"artistId"]);
    if (aid.length > 0) album.artistId = [NSString stringWithFormat:@"it_%@", aid];
    album.coverURL = SPStringFromValue(dict[@"artworkUrl100"]);
    album.trackCount = [dict[@"trackCount"] integerValue];
    return album;
}

- (nullable NSString *)neteaseNumericId {
    if ([self.albumId hasPrefix:@"ne_"]) {
        return [self.albumId substringFromIndex:3];
    }
    return nil;
}

@end

@implementation SPArtistModel

+ (nullable instancetype)artistFromNeteaseDict:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *rawId = SPStringFromValue(dict[@"id"]);
    if (rawId.length == 0) return nil;

    SPArtistModel *artist = [[SPArtistModel alloc] init];
    artist.artistId = [NSString stringWithFormat:@"ne_%@", rawId];
    artist.name = SPStringFromValue(dict[@"name"]);
    artist.avatarURL = SPStringFromValue(dict[@"picUrl"]);
    if (artist.avatarURL.length == 0) artist.avatarURL = SPStringFromValue(dict[@"img1v1Url"]);
    artist.briefDesc = SPStringFromValue(dict[@"briefDesc"]);
    artist.followerCount = [dict[@"musicSize"] integerValue] * 12450 + 58000;
    return artist;
}

+ (nullable instancetype)artistFromITunesDict:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *aid = SPStringFromValue(dict[@"artistId"]);
    if (aid.length == 0) return nil;
    SPArtistModel *artist = [[SPArtistModel alloc] init];
    artist.artistId = [NSString stringWithFormat:@"it_%@", aid];
    artist.name = SPStringFromValue(dict[@"artistName"]);
    return artist;
}

- (nullable NSString *)neteaseNumericId {
    if ([self.artistId hasPrefix:@"ne_"]) {
        return [self.artistId substringFromIndex:3];
    }
    return nil;
}

@end

@implementation SPPlaylistModel

+ (nullable instancetype)playlistFromNeteaseDict:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *rawId = SPStringFromValue(dict[@"id"]);
    if (rawId.length == 0) return nil;

    SPPlaylistModel *pl = [[SPPlaylistModel alloc] init];
    pl.playlistId = [NSString stringWithFormat:@"ne_%@", rawId];
    pl.userId = @"";
    pl.name = SPStringFromValue(dict[@"name"]);
    pl.descriptionText = SPStringFromValue(dict[@"description"]);
    pl.coverURL = SPStringFromValue(dict[@"coverImgUrl"]);
    if (pl.coverURL.length == 0) pl.coverURL = SPStringFromValue(dict[@"picUrl"]);
    pl.isUserCreated = NO;
    pl.songCount = [dict[@"trackCount"] integerValue];
    NSDictionary *creator = [dict[@"creator"] isKindOfClass:[NSDictionary class]] ? dict[@"creator"] : nil;
    pl.creatorName = creator ? SPStringFromValue(creator[@"nickname"]) : @"Spotify 精选";
    pl.createdAt = [[NSDate date] timeIntervalSince1970];
    pl.updatedAt = pl.createdAt;
    return pl;
}

- (nullable NSString *)neteaseNumericId {
    if ([self.playlistId hasPrefix:@"ne_"]) {
        return [self.playlistId substringFromIndex:3];
    }
    return nil;
}

@end

@implementation SPPlaylistSongModel
@end

@implementation SPSearchHistoryModel
@end

@implementation SPDownloadModel
@end

@implementation SPFavoriteModel
@end

@implementation SPPlayHistoryModel
@end

@implementation SPLyricLine
@end

@implementation SPLyricModel

+ (instancetype)lyricModelWithSongId:(NSString *)songId lrcString:(nullable NSString *)lrcString sourceName:(nullable NSString *)sourceName {
    SPLyricModel *model = [[SPLyricModel alloc] init];
    model.songId = songId ?: @"";
    model.sourceName = sourceName;

    if (lrcString.length == 0) {
        model.lines = @[];
        model.isSynced = NO;
        return model;
    }

    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"\\[(\\d{1,3}):(\\d{2})(?:\\.(\\d{1,3}))?\\]"
                                                                           options:0
                                                                             error:nil];
    NSMutableArray<SPLyricLine *> *parsed = [NSMutableArray array];
    NSArray<NSString *> *rawLines = [lrcString componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    BOOL foundTimestamp = NO;

    for (NSString *rawLine in rawLines) {
        NSString *trimmed = [rawLine stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (trimmed.length == 0) continue;

        NSArray<NSTextCheckingResult *> *matches = [regex matchesInString:trimmed options:0 range:NSMakeRange(0, trimmed.length)];
        if (matches.count == 0) {
            continue;
        }
        foundTimestamp = YES;
        NSTextCheckingResult *lastMatch = matches.lastObject;
        NSUInteger textStart = lastMatch.range.location + lastMatch.range.length;
        NSString *lyricText = textStart < trimmed.length ? [[trimmed substringFromIndex:textStart] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] : @"";
        if (lyricText.length == 0) continue;

        for (NSTextCheckingResult *match in matches) {
            NSInteger mins = [[trimmed substringWithRange:[match rangeAtIndex:1]] integerValue];
            NSInteger secs = [[trimmed substringWithRange:[match rangeAtIndex:2]] integerValue];
            double frac = 0.0;
            NSRange fracRange = [match rangeAtIndex:3];
            if (fracRange.location != NSNotFound) {
                NSString *fracStr = [trimmed substringWithRange:fracRange];
                double val = [fracStr doubleValue];
                frac = (fracStr.length == 3) ? (val / 1000.0) : (val / 100.0);
            }
            SPLyricLine *line = [[SPLyricLine alloc] init];
            line.time = mins * 60.0 + secs + frac;
            line.text = lyricText;
            [parsed addObject:line];
        }
    }

    if (foundTimestamp && parsed.count > 0) {
        [parsed sortUsingComparator:^NSComparisonResult(SPLyricLine *a, SPLyricLine *b) {
            if (a.time < b.time) return NSOrderedAscending;
            if (a.time > b.time) return NSOrderedDescending;
            return NSOrderedSame;
        }];
        model.lines = [parsed copy];
        model.isSynced = YES;
    } else {
        // 纯文本歌词兜底
        NSMutableArray<SPLyricLine *> *plainLines = [NSMutableArray array];
        for (NSString *rawLine in rawLines) {
            NSString *trimmed = [rawLine stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (trimmed.length == 0) continue;
            SPLyricLine *line = [[SPLyricLine alloc] init];
            line.time = 0;
            line.text = trimmed;
            [plainLines addObject:line];
        }
        model.lines = [plainLines copy];
        model.isSynced = NO;
    }

    return model;
}

- (NSInteger)lineIndexForTime:(NSTimeInterval)time {
    if (!self.isSynced || self.lines.count == 0) {
        return NSNotFound;
    }
    NSInteger low = 0;
    NSInteger high = (NSInteger)self.lines.count - 1;
    NSInteger result = 0;
    while (low <= high) {
        NSInteger mid = low + (high - low) / 2;
        if (self.lines[mid].time <= time + 0.15) {
            result = mid;
            low = mid + 1;
        } else {
            high = mid - 1;
        }
    }
    return result;
}

@end
