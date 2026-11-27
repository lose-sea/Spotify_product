//
//  SPDatabaseManager.mm
//  Spotify_MusicPlayer
//
//  WCDB.objc 2.1.16 持久化实现（严格隔离在 .mm 内）
//

#import "SPDatabaseManager.h"
#import "SPConstants.h"
#import <WCDBObjc/WCDBObjc.h>

#pragma mark - Table Names

static NSString * const kTableUser          = @"sp_user";
static NSString * const kTableSong          = @"sp_song";
static NSString * const kTableAlbum         = @"sp_album";
static NSString * const kTableArtist        = @"sp_artist";
static NSString * const kTablePlaylist      = @"sp_playlist";
static NSString * const kTablePlaylistSong  = @"sp_playlist_song";
static NSString * const kTableSearchHistory = @"sp_search_history";
static NSString * const kTableDownload      = @"sp_download";
static NSString * const kTableFavorite      = @"sp_favorite";
static NSString * const kTablePlayHistory   = @"sp_play_history";

#pragma mark - WCDB Table Coding Bindings

@interface SPUserModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(userId)
WCDB_PROPERTY(username)
WCDB_PROPERTY(nickname)
WCDB_PROPERTY(avatarURL)
WCDB_PROPERTY(bio)
WCDB_PROPERTY(passwordSalt)
WCDB_PROPERTY(passwordHash)
WCDB_PROPERTY(createdAt)
WCDB_PROPERTY(updatedAt)
@end

@implementation SPUserModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPUserModel)
WCDB_SYNTHESIZE(userId)
WCDB_SYNTHESIZE(username)
WCDB_SYNTHESIZE(nickname)
WCDB_SYNTHESIZE(avatarURL)
WCDB_SYNTHESIZE(bio)
WCDB_SYNTHESIZE(passwordSalt)
WCDB_SYNTHESIZE(passwordHash)
WCDB_SYNTHESIZE(createdAt)
WCDB_SYNTHESIZE(updatedAt)
WCDB_PRIMARY(userId)
WCDB_UNIQUE(username)
@end

@interface SPSongModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(songId)
WCDB_PROPERTY(title)
WCDB_PROPERTY(artistId)
WCDB_PROPERTY(artistName)
WCDB_PROPERTY(albumId)
WCDB_PROPERTY(albumName)
WCDB_PROPERTY(coverURL)
WCDB_PROPERTY(duration)
WCDB_PROPERTY(source)
WCDB_PROPERTY(playability)
WCDB_PROPERTY(updatedAt)
@end

@implementation SPSongModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPSongModel)
WCDB_SYNTHESIZE(songId)
WCDB_SYNTHESIZE(title)
WCDB_SYNTHESIZE(artistId)
WCDB_SYNTHESIZE(artistName)
WCDB_SYNTHESIZE(albumId)
WCDB_SYNTHESIZE(albumName)
WCDB_SYNTHESIZE(coverURL)
WCDB_SYNTHESIZE(duration)
WCDB_SYNTHESIZE(source)
WCDB_SYNTHESIZE(playability)
WCDB_SYNTHESIZE(updatedAt)
WCDB_PRIMARY(songId)
@end

@interface SPAlbumModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(albumId)
WCDB_PROPERTY(name)
WCDB_PROPERTY(artistId)
WCDB_PROPERTY(artistName)
WCDB_PROPERTY(coverURL)
WCDB_PROPERTY(publishTime)
WCDB_PROPERTY(trackCount)
WCDB_PROPERTY(summary)
@end

@implementation SPAlbumModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPAlbumModel)
WCDB_SYNTHESIZE(albumId)
WCDB_SYNTHESIZE(name)
WCDB_SYNTHESIZE(artistId)
WCDB_SYNTHESIZE(artistName)
WCDB_SYNTHESIZE(coverURL)
WCDB_SYNTHESIZE(publishTime)
WCDB_SYNTHESIZE(trackCount)
WCDB_SYNTHESIZE(summary)
WCDB_PRIMARY(albumId)
@end

@interface SPArtistModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(artistId)
WCDB_PROPERTY(name)
WCDB_PROPERTY(avatarURL)
WCDB_PROPERTY(briefDesc)
WCDB_PROPERTY(followerCount)
@end

@implementation SPArtistModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPArtistModel)
WCDB_SYNTHESIZE(artistId)
WCDB_SYNTHESIZE(name)
WCDB_SYNTHESIZE(avatarURL)
WCDB_SYNTHESIZE(briefDesc)
WCDB_SYNTHESIZE(followerCount)
WCDB_PRIMARY(artistId)
@end

@interface SPPlaylistModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(playlistId)
WCDB_PROPERTY(userId)
WCDB_PROPERTY(name)
WCDB_PROPERTY(descriptionText)
WCDB_PROPERTY(coverURL)
WCDB_PROPERTY(isUserCreated)
WCDB_PROPERTY(songCount)
WCDB_PROPERTY(createdAt)
WCDB_PROPERTY(updatedAt)
@end

@implementation SPPlaylistModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPPlaylistModel)
WCDB_SYNTHESIZE(playlistId)
WCDB_SYNTHESIZE(userId)
WCDB_SYNTHESIZE(name)
WCDB_SYNTHESIZE(descriptionText)
WCDB_SYNTHESIZE(coverURL)
WCDB_SYNTHESIZE(isUserCreated)
WCDB_SYNTHESIZE(songCount)
WCDB_SYNTHESIZE(createdAt)
WCDB_SYNTHESIZE(updatedAt)
WCDB_PRIMARY(playlistId)
WCDB_INDEX("_idx_pl_user", userId)
@end

@interface SPPlaylistSongModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(recordId)
WCDB_PROPERTY(playlistId)
WCDB_PROPERTY(songId)
WCDB_PROPERTY(sortOrder)
WCDB_PROPERTY(addedAt)
@end

@implementation SPPlaylistSongModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPPlaylistSongModel)
WCDB_SYNTHESIZE(recordId)
WCDB_SYNTHESIZE(playlistId)
WCDB_SYNTHESIZE(songId)
WCDB_SYNTHESIZE(sortOrder)
WCDB_SYNTHESIZE(addedAt)
WCDB_PRIMARY(recordId)
WCDB_INDEX("_idx_pls_pl", playlistId)
@end

@interface SPSearchHistoryModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(recordId)
WCDB_PROPERTY(userId)
WCDB_PROPERTY(keyword)
WCDB_PROPERTY(searchedAt)
@end

@implementation SPSearchHistoryModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPSearchHistoryModel)
WCDB_SYNTHESIZE(recordId)
WCDB_SYNTHESIZE(userId)
WCDB_SYNTHESIZE(keyword)
WCDB_SYNTHESIZE(searchedAt)
WCDB_PRIMARY(recordId)
WCDB_INDEX("_idx_sh_user", userId)
@end

@interface SPDownloadModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(downloadId)
WCDB_PROPERTY(userId)
WCDB_PROPERTY(songId)
WCDB_PROPERTY(status)
WCDB_PROPERTY(progress)
WCDB_PROPERTY(totalBytes)
WCDB_PROPERTY(downloadedBytes)
WCDB_PROPERTY(relativeFilePath)
WCDB_PROPERTY(resumeDataPath)
WCDB_PROPERTY(errorMessage)
WCDB_PROPERTY(createdAt)
WCDB_PROPERTY(updatedAt)
@end

@implementation SPDownloadModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPDownloadModel)
WCDB_SYNTHESIZE(downloadId)
WCDB_SYNTHESIZE(userId)
WCDB_SYNTHESIZE(songId)
WCDB_SYNTHESIZE(status)
WCDB_SYNTHESIZE(progress)
WCDB_SYNTHESIZE(totalBytes)
WCDB_SYNTHESIZE(downloadedBytes)
WCDB_SYNTHESIZE(relativeFilePath)
WCDB_SYNTHESIZE(resumeDataPath)
WCDB_SYNTHESIZE(errorMessage)
WCDB_SYNTHESIZE(createdAt)
WCDB_SYNTHESIZE(updatedAt)
WCDB_PRIMARY(downloadId)
WCDB_INDEX("_idx_dl_user", userId)
@end

@interface SPFavoriteModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(recordId)
WCDB_PROPERTY(userId)
WCDB_PROPERTY(targetType)
WCDB_PROPERTY(targetId)
WCDB_PROPERTY(createdAt)
@end

@implementation SPFavoriteModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPFavoriteModel)
WCDB_SYNTHESIZE(recordId)
WCDB_SYNTHESIZE(userId)
WCDB_SYNTHESIZE(targetType)
WCDB_SYNTHESIZE(targetId)
WCDB_SYNTHESIZE(createdAt)
WCDB_PRIMARY(recordId)
WCDB_INDEX("_idx_fav_user", userId)
@end

@interface SPPlayHistoryModel (WCTTableCoding) <WCTTableCoding>
WCDB_PROPERTY(recordId)
WCDB_PROPERTY(userId)
WCDB_PROPERTY(songId)
WCDB_PROPERTY(playedAt)
WCDB_PROPERTY(playCount)
@end

@implementation SPPlayHistoryModel (WCTTableCoding)
WCDB_IMPLEMENTATION(SPPlayHistoryModel)
WCDB_SYNTHESIZE(recordId)
WCDB_SYNTHESIZE(userId)
WCDB_SYNTHESIZE(songId)
WCDB_SYNTHESIZE(playedAt)
WCDB_SYNTHESIZE(playCount)
WCDB_PRIMARY(recordId)
WCDB_INDEX("_idx_ph_user", userId)
@end

#pragma mark - SPDatabaseManager

@interface SPDatabaseManager ()

@property (nonatomic, strong) WCTDatabase *database;
@property (nonatomic, strong) dispatch_queue_t dbQueue;

@end

@implementation SPDatabaseManager

+ (instancetype)sharedManager {
    static SPDatabaseManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPDatabaseManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _dbQueue = dispatch_queue_create("com.sp.database.serial", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (void)setupDatabase {
    dispatch_sync(self.dbQueue, ^{
        if (self.database) return;

        NSString *docsDir = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
        NSString *dbDir = [docsDir stringByAppendingPathComponent:@"Database"];
        [[NSFileManager defaultManager] createDirectoryAtPath:dbDir withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *dbPath = [dbDir stringByAppendingPathComponent:@"spotify_player.db"];

        self.database = [[WCTDatabase alloc] initWithPath:dbPath];
        [self.database createTable:kTableUser withClass:SPUserModel.class];
        [self.database createTable:kTableSong withClass:SPSongModel.class];
        [self.database createTable:kTableAlbum withClass:SPAlbumModel.class];
        [self.database createTable:kTableArtist withClass:SPArtistModel.class];
        [self.database createTable:kTablePlaylist withClass:SPPlaylistModel.class];
        [self.database createTable:kTablePlaylistSong withClass:SPPlaylistSongModel.class];
        [self.database createTable:kTableSearchHistory withClass:SPSearchHistoryModel.class];
        [self.database createTable:kTableDownload withClass:SPDownloadModel.class];
        [self.database createTable:kTableFavorite withClass:SPFavoriteModel.class];
        [self.database createTable:kTablePlayHistory withClass:SPPlayHistoryModel.class];

        NSInteger currentVer = [[NSUserDefaults standardUserDefaults] integerForKey:SPDBSchemaVersionKey];
        if (currentVer < 1) {
            [[NSUserDefaults standardUserDefaults] setInteger:1 forKey:SPDBSchemaVersionKey];
        }
    });
}

#pragma mark - User

- (void)saveUser:(SPUserModel *)user completion:(nullable void (^)(BOOL))completion {
    dispatch_async(self.dbQueue, ^{
        BOOL ok = [self.database insertOrReplaceObject:user intoTable:kTableUser];
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(ok); });
        }
    });
}

- (void)fetchUserByUsername:(NSString *)username completion:(void (^)(SPUserModel * _Nullable))completion {
    dispatch_async(self.dbQueue, ^{
        SPUserModel *user = [self.database getObjectOfClass:SPUserModel.class
                                                  fromTable:kTableUser
                                                      where:SPUserModel.username == username];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(user);
        });
    });
}

- (void)fetchUserById:(NSString *)userId completion:(void (^)(SPUserModel * _Nullable))completion {
    dispatch_async(self.dbQueue, ^{
        SPUserModel *user = [self.database getObjectOfClass:SPUserModel.class
                                                  fromTable:kTableUser
                                                      where:SPUserModel.userId == userId];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(user);
        });
    });
}

- (void)updateNickname:(NSString *)nickname forUserId:(NSString *)userId completion:(nullable void (^)(BOOL))completion {
    dispatch_async(self.dbQueue, ^{
        SPUserModel *user = [self.database getObjectOfClass:SPUserModel.class
                                                  fromTable:kTableUser
                                                      where:SPUserModel.userId == userId];
        BOOL ok = NO;
        if (user) {
            user.nickname = nickname;
            user.updatedAt = [[NSDate date] timeIntervalSince1970];
            ok = [self.database insertOrReplaceObject:user intoTable:kTableUser];
        }
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(ok); });
        }
    });
}

#pragma mark - Song Cache

- (void)saveSong:(SPSongModel *)song {
    if (song.songId.length == 0) return;
    dispatch_async(self.dbQueue, ^{
        [self.database insertOrReplaceObject:song intoTable:kTableSong];
    });
}

- (void)saveSongs:(NSArray<SPSongModel *> *)songs {
    if (songs.count == 0) return;
    dispatch_async(self.dbQueue, ^{
        [self.database insertOrReplaceObjects:songs intoTable:kTableSong];
    });
}

- (void)fetchSongById:(NSString *)songId completion:(void (^)(SPSongModel * _Nullable))completion {
    dispatch_async(self.dbQueue, ^{
        SPSongModel *song = [self.database getObjectOfClass:SPSongModel.class
                                                  fromTable:kTableSong
                                                      where:SPSongModel.songId == songId];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(song);
        });
    });
}

#pragma mark - Playlists

- (void)createPlaylist:(SPPlaylistModel *)playlist completion:(nullable void (^)(BOOL))completion {
    dispatch_async(self.dbQueue, ^{
        BOOL ok = [self.database insertOrReplaceObject:playlist intoTable:kTablePlaylist];
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:SPLibraryDidUpdateNotification object:nil];
            if (completion) completion(ok);
        });
    });
}

- (void)deletePlaylist:(NSString *)playlistId completion:(nullable void (^)(BOOL))completion {
    dispatch_async(self.dbQueue, ^{
        [self.database deleteFromTable:kTablePlaylistSong where:SPPlaylistSongModel.playlistId == playlistId];
        BOOL ok = [self.database deleteFromTable:kTablePlaylist where:SPPlaylistModel.playlistId == playlistId];
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:SPLibraryDidUpdateNotification object:nil];
            if (completion) completion(ok);
        });
    });
}

- (void)fetchPlaylistsForUserId:(NSString *)userId completion:(void (^)(NSArray<SPPlaylistModel *> *))completion {
    dispatch_async(self.dbQueue, ^{
        NSArray<SPPlaylistModel *> *list = [self.database getObjectsOfClass:SPPlaylistModel.class
                                                                  fromTable:kTablePlaylist
                                                                      where:SPPlaylistModel.userId == userId
                                                                    orders:SPPlaylistModel.updatedAt.asOrder(WCTOrderedDescending)];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(list ?: @[]);
        });
    });
}

- (NSInteger)nextUniqueRecordId {
    static NSInteger counter = 0;
    counter += 1;
    return (NSInteger)([[NSDate date] timeIntervalSince1970] * 1000.0) * 100 + (counter % 100);
}

- (void)addSong:(SPSongModel *)song toPlaylistId:(NSString *)playlistId completion:(nullable void (^)(BOOL))completion {
    if (song.songId.length == 0 || playlistId.length == 0) {
        if (completion) completion(NO);
        return;
    }
    dispatch_async(self.dbQueue, ^{
        [self.database insertOrReplaceObject:song intoTable:kTableSong];
        SPPlaylistSongModel *existing = [self.database getObjectOfClass:SPPlaylistSongModel.class
                                                              fromTable:kTablePlaylistSong
                                                                  where:SPPlaylistSongModel.playlistId == playlistId && SPPlaylistSongModel.songId == song.songId];
        BOOL ok = YES;
        if (!existing) {
            SPPlaylistSongModel *rel = [[SPPlaylistSongModel alloc] init];
            rel.recordId = [self nextUniqueRecordId];
            rel.playlistId = playlistId;
            rel.songId = song.songId;
            rel.addedAt = [[NSDate date] timeIntervalSince1970];
            ok = [self.database insertOrReplaceObject:rel intoTable:kTablePlaylistSong];

            NSArray *allRels = [self.database getObjectsOfClass:SPPlaylistSongModel.class
                                                      fromTable:kTablePlaylistSong
                                                          where:SPPlaylistSongModel.playlistId == playlistId];
            SPPlaylistModel *pl = [self.database getObjectOfClass:SPPlaylistModel.class
                                                        fromTable:kTablePlaylist
                                                            where:SPPlaylistModel.playlistId == playlistId];
            if (pl) {
                pl.songCount = allRels.count;
                if (pl.coverURL.length == 0 && song.coverURL.length > 0) {
                    pl.coverURL = song.coverURL;
                }
                pl.updatedAt = [[NSDate date] timeIntervalSince1970];
                [self.database insertOrReplaceObject:pl intoTable:kTablePlaylist];
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:SPLibraryDidUpdateNotification object:nil];
            if (completion) completion(ok);
        });
    });
}

- (void)removeSongId:(NSString *)songId fromPlaylistId:(NSString *)playlistId completion:(nullable void (^)(BOOL))completion {
    dispatch_async(self.dbQueue, ^{
        BOOL ok = [self.database deleteFromTable:kTablePlaylistSong
                                           where:SPPlaylistSongModel.playlistId == playlistId && SPPlaylistSongModel.songId == songId];
        NSArray *allRels = [self.database getObjectsOfClass:SPPlaylistSongModel.class
                                                  fromTable:kTablePlaylistSong
                                                      where:SPPlaylistSongModel.playlistId == playlistId];
        SPPlaylistModel *pl = [self.database getObjectOfClass:SPPlaylistModel.class
                                                    fromTable:kTablePlaylist
                                                        where:SPPlaylistModel.playlistId == playlistId];
        if (pl) {
            pl.songCount = allRels.count;
            pl.updatedAt = [[NSDate date] timeIntervalSince1970];
            [self.database insertOrReplaceObject:pl intoTable:kTablePlaylist];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:SPLibraryDidUpdateNotification object:nil];
            if (completion) completion(ok);
        });
    });
}

- (void)fetchSongsInPlaylistId:(NSString *)playlistId completion:(void (^)(NSArray<SPSongModel *> *))completion {
    dispatch_async(self.dbQueue, ^{
        NSArray<SPPlaylistSongModel *> *rels = [self.database getObjectsOfClass:SPPlaylistSongModel.class
                                                                      fromTable:kTablePlaylistSong
                                                                          where:SPPlaylistSongModel.playlistId == playlistId
                                                                        orders:SPPlaylistSongModel.addedAt.asOrder(WCTOrderedDescending)];
        NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
        for (SPPlaylistSongModel *rel in rels) {
            SPSongModel *song = [self.database getObjectOfClass:SPSongModel.class
                                                      fromTable:kTableSong
                                                          where:SPSongModel.songId == rel.songId];
            if (song) [songs addObject:song];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion([songs copy]);
        });
    });
}

#pragma mark - Favorites

- (void)setFavorite:(BOOL)isFav targetType:(SPFavoriteTargetType)type targetId:(NSString *)targetId userId:(NSString *)userId completion:(nullable void (^)(BOOL))completion {
    if (targetId.length == 0 || userId.length == 0) {
        if (completion) completion(NO);
        return;
    }
    dispatch_async(self.dbQueue, ^{
        BOOL ok = YES;
        if (isFav) {
            SPFavoriteModel *existing = [self.database getObjectOfClass:SPFavoriteModel.class
                                                              fromTable:kTableFavorite
                                                                  where:SPFavoriteModel.userId == userId &&
                                                                        SPFavoriteModel.targetType == (NSInteger)type &&
                                                                        SPFavoriteModel.targetId == targetId];
            if (!existing) {
                SPFavoriteModel *fav = [[SPFavoriteModel alloc] init];
                fav.recordId = [self nextUniqueRecordId];
                fav.userId = userId;
                fav.targetType = type;
                fav.targetId = targetId;
                fav.createdAt = [[NSDate date] timeIntervalSince1970];
                ok = [self.database insertOrReplaceObject:fav intoTable:kTableFavorite];
            }
        } else {
            ok = [self.database deleteFromTable:kTableFavorite
                                          where:SPFavoriteModel.userId == userId &&
                                                SPFavoriteModel.targetType == (NSInteger)type &&
                                                SPFavoriteModel.targetId == targetId];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:SPFavoritesDidUpdateNotification object:nil];
            if (completion) completion(ok);
        });
    });
}

- (void)isFavoriteTargetType:(SPFavoriteTargetType)type targetId:(NSString *)targetId userId:(NSString *)userId completion:(void (^)(BOOL))completion {
    dispatch_async(self.dbQueue, ^{
        SPFavoriteModel *existing = [self.database getObjectOfClass:SPFavoriteModel.class
                                                          fromTable:kTableFavorite
                                                              where:SPFavoriteModel.userId == userId &&
                                                                    SPFavoriteModel.targetType == (NSInteger)type &&
                                                                    SPFavoriteModel.targetId == targetId];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(existing != nil);
        });
    });
}

- (void)fetchFavoriteSongsForUserId:(NSString *)userId completion:(void (^)(NSArray<SPSongModel *> *))completion {
    dispatch_async(self.dbQueue, ^{
        NSArray<SPFavoriteModel *> *favs = [self.database getObjectsOfClass:SPFavoriteModel.class
                                                                  fromTable:kTableFavorite
                                                                      where:SPFavoriteModel.userId == userId &&
                                                                            SPFavoriteModel.targetType == (NSInteger)SPFavoriteTargetTypeSong
                                                                    orders:SPFavoriteModel.createdAt.asOrder(WCTOrderedDescending)];
        NSMutableArray<SPSongModel *> *songs = [NSMutableArray array];
        for (SPFavoriteModel *fav in favs) {
            SPSongModel *song = [self.database getObjectOfClass:SPSongModel.class
                                                      fromTable:kTableSong
                                                          where:SPSongModel.songId == fav.targetId];
            if (song) [songs addObject:song];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion([songs copy]);
        });
    });
}

- (void)fetchFavoriteIdsForTargetType:(SPFavoriteTargetType)type userId:(NSString *)userId completion:(void (^)(NSArray<NSString *> *))completion {
    dispatch_async(self.dbQueue, ^{
        NSArray<SPFavoriteModel *> *favs = [self.database getObjectsOfClass:SPFavoriteModel.class
                                                                  fromTable:kTableFavorite
                                                                      where:SPFavoriteModel.userId == userId &&
                                                                            SPFavoriteModel.targetType == (NSInteger)type
                                                                    orders:SPFavoriteModel.createdAt.asOrder(WCTOrderedDescending)];
        NSMutableArray<NSString *> *ids = [NSMutableArray array];
        for (SPFavoriteModel *fav in favs) {
            if (fav.targetId.length > 0) [ids addObject:fav.targetId];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion([ids copy]);
        });
    });
}

#pragma mark - Search History

- (void)saveSearchKeyword:(NSString *)keyword forUserId:(NSString *)userId {
    NSString *trimmed = [keyword stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0 || userId.length == 0) return;
    dispatch_async(self.dbQueue, ^{
        [self.database deleteFromTable:kTableSearchHistory
                                 where:SPSearchHistoryModel.userId == userId && SPSearchHistoryModel.keyword == trimmed];
        SPSearchHistoryModel *item = [[SPSearchHistoryModel alloc] init];
        item.recordId = [self nextUniqueRecordId];
        item.userId = userId;
        item.keyword = trimmed;
        item.searchedAt = [[NSDate date] timeIntervalSince1970];
        [self.database insertOrReplaceObject:item intoTable:kTableSearchHistory];
    });
}

- (void)fetchSearchHistoryForUserId:(NSString *)userId limit:(NSInteger)limit completion:(void (^)(NSArray<SPSearchHistoryModel *> *))completion {
    dispatch_async(self.dbQueue, ^{
        NSArray<SPSearchHistoryModel *> *items = [self.database getObjectsOfClass:SPSearchHistoryModel.class
                                                                        fromTable:kTableSearchHistory
                                                                            where:SPSearchHistoryModel.userId == userId
                                                                          orders:SPSearchHistoryModel.searchedAt.asOrder(WCTOrderedDescending)
                                                                            limit:limit];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(items ?: @[]);
        });
    });
}

- (void)deleteSearchKeyword:(NSString *)keyword forUserId:(NSString *)userId completion:(nullable void (^)(void))completion {
    dispatch_async(self.dbQueue, ^{
        [self.database deleteFromTable:kTableSearchHistory
                                 where:SPSearchHistoryModel.userId == userId && SPSearchHistoryModel.keyword == keyword];
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), completion);
        }
    });
}

- (void)clearSearchHistoryForUserId:(NSString *)userId completion:(nullable void (^)(void))completion {
    dispatch_async(self.dbQueue, ^{
        [self.database deleteFromTable:kTableSearchHistory where:SPSearchHistoryModel.userId == userId];
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), completion);
        }
    });
}

#pragma mark - Play History

- (void)recordPlaySong:(SPSongModel *)song forUserId:(NSString *)userId {
    if (song.songId.length == 0 || userId.length == 0) return;
    dispatch_async(self.dbQueue, ^{
        [self.database insertOrReplaceObject:song intoTable:kTableSong];
        SPPlayHistoryModel *existing = [self.database getObjectOfClass:SPPlayHistoryModel.class
                                                             fromTable:kTablePlayHistory
                                                                 where:SPPlayHistoryModel.userId == userId && SPPlayHistoryModel.songId == song.songId];
        if (existing) {
            existing.playedAt = [[NSDate date] timeIntervalSince1970];
            existing.playCount += 1;
            [self.database insertOrReplaceObject:existing intoTable:kTablePlayHistory];
        } else {
            SPPlayHistoryModel *item = [[SPPlayHistoryModel alloc] init];
            item.recordId = [self nextUniqueRecordId];
            item.userId = userId;
            item.songId = song.songId;
            item.playedAt = [[NSDate date] timeIntervalSince1970];
            item.playCount = 1;
            [self.database insertOrReplaceObject:item intoTable:kTablePlayHistory];
        }
    });
}

- (void)fetchPlayHistoryForUserId:(NSString *)userId limit:(NSInteger)limit completion:(void (^)(NSArray<SPPlayHistoryModel *> *))completion {
    dispatch_async(self.dbQueue, ^{
        NSArray<SPPlayHistoryModel *> *items = [self.database getObjectsOfClass:SPPlayHistoryModel.class
                                                                      fromTable:kTablePlayHistory
                                                                          where:SPPlayHistoryModel.userId == userId
                                                                        orders:SPPlayHistoryModel.playedAt.asOrder(WCTOrderedDescending)
                                                                          limit:limit];
        for (SPPlayHistoryModel *item in items) {
            item.song = [self.database getObjectOfClass:SPSongModel.class
                                              fromTable:kTableSong
                                                  where:SPSongModel.songId == item.songId];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(items ?: @[]);
        });
    });
}

- (void)clearPlayHistoryForUserId:(NSString *)userId completion:(nullable void (^)(void))completion {
    dispatch_async(self.dbQueue, ^{
        [self.database deleteFromTable:kTablePlayHistory where:SPPlayHistoryModel.userId == userId];
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), completion);
        }
    });
}

#pragma mark - Downloads

- (void)saveDownload:(SPDownloadModel *)download {
    if (download.downloadId.length == 0) return;
    dispatch_async(self.dbQueue, ^{
        if (download.song) {
            [self.database insertOrReplaceObject:download.song intoTable:kTableSong];
        }
        [self.database insertOrReplaceObject:download intoTable:kTableDownload];
    });
}

- (void)deleteDownloadForSongId:(NSString *)songId userId:(NSString *)userId completion:(nullable void (^)(void))completion {
    dispatch_async(self.dbQueue, ^{
        [self.database deleteFromTable:kTableDownload
                                 where:SPDownloadModel.userId == userId && SPDownloadModel.songId == songId];
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), completion);
        }
    });
}

- (void)fetchDownloadsForUserId:(NSString *)userId completion:(void (^)(NSArray<SPDownloadModel *> *))completion {
    dispatch_async(self.dbQueue, ^{
        NSArray<SPDownloadModel *> *items = [self.database getObjectsOfClass:SPDownloadModel.class
                                                                   fromTable:kTableDownload
                                                                       where:SPDownloadModel.userId == userId
                                                                     orders:SPDownloadModel.updatedAt.asOrder(WCTOrderedDescending)];
        for (SPDownloadModel *item in items) {
            item.song = [self.database getObjectOfClass:SPSongModel.class
                                              fromTable:kTableSong
                                                  where:SPSongModel.songId == item.songId];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(items ?: @[]);
        });
    });
}

- (void)fetchDownloadForSongId:(NSString *)songId userId:(NSString *)userId completion:(void (^)(SPDownloadModel * _Nullable))completion {
    dispatch_async(self.dbQueue, ^{
        SPDownloadModel *item = [self.database getObjectOfClass:SPDownloadModel.class
                                                      fromTable:kTableDownload
                                                          where:SPDownloadModel.userId == userId && SPDownloadModel.songId == songId];
        if (item) {
            item.song = [self.database getObjectOfClass:SPSongModel.class
                                              fromTable:kTableSong
                                                  where:SPSongModel.songId == item.songId];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(item);
        });
    });
}

@end
