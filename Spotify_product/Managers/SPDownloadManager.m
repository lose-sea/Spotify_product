//
//  SPDownloadManager.m
//  Spotify_MusicPlayer
//

#import "SPDownloadManager.h"
#import "SPConstants.h"
#import "SPDatabaseManager.h"
#import "SPUserService.h"
#import "SPMusicService.h"
#import "SPToastView.h"

@interface SPDownloadManager () <NSURLSessionDownloadDelegate>

@property (nonatomic, strong) NSURLSession *downloadSession;
@property (nonatomic, strong) NSMutableDictionary<NSString *, SPDownloadModel *> *downloadsBySongId;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSURLSessionDownloadTask *> *tasksBySongId;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, NSString *> *songIdByTaskId;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *lastProgressNotifyTime;

@end

@implementation SPDownloadManager

+ (instancetype)sharedManager {
    static SPDownloadManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPDownloadManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _downloadsBySongId = [NSMutableDictionary dictionary];
        _tasksBySongId = [NSMutableDictionary dictionary];
        _songIdByTaskId = [NSMutableDictionary dictionary];
        _lastProgressNotifyTime = [NSMutableDictionary dictionary];

        NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
        config.HTTPMaximumConnectionsPerHost = 3;
        _downloadSession = [NSURLSession sessionWithConfiguration:config delegate:self delegateQueue:[NSOperationQueue mainQueue]];

        [[NSFileManager defaultManager] createDirectoryAtPath:[self downloadsDirectory]
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:nil];
    }
    return self;
}

- (NSString *)documentsDirectory {
    return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
}

- (NSString *)downloadsDirectory {
    return [[self documentsDirectory] stringByAppendingPathComponent:@"Downloads"];
}

- (NSString *)currentUserId {
    return [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
}

- (void)loadDownloadsForCurrentUser {
    NSString *uid = [self currentUserId];
    __weak typeof(self) weakSelf = self;
    [[SPDatabaseManager sharedManager] fetchDownloadsForUserId:uid completion:^(NSArray<SPDownloadModel *> *items) {
        [weakSelf.downloadsBySongId removeAllObjects];
        for (SPDownloadModel *item in items) {
            if (item.status == SPDownloadStatusDownloading || item.status == SPDownloadStatusWaiting) {
                item.status = SPDownloadStatusPaused;
            }
            if (item.songId.length > 0) {
                weakSelf.downloadsBySongId[item.songId] = item;
            }
        }
        [weakSelf notifyUpdate];
    }];
}

- (nullable NSString *)localAudioFilePathForSongId:(NSString *)songId {
    if (songId.length == 0) return nil;
    SPDownloadModel *model = self.downloadsBySongId[songId];
    if (model && model.status == SPDownloadStatusCompleted && model.relativeFilePath.length > 0) {
        NSString *fullPath = [[self documentsDirectory] stringByAppendingPathComponent:model.relativeFilePath];
        if ([[NSFileManager defaultManager] fileExistsAtPath:fullPath]) {
            return fullPath;
        }
    }
    // 兜底检查物理文件
    for (NSString *ext in @[@"mp3", @"m4a"]) {
        NSString *candidate = [[self downloadsDirectory] stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.%@", songId, ext]];
        if ([[NSFileManager defaultManager] fileExistsAtPath:candidate]) {
            return candidate;
        }
    }
    return nil;
}

- (nullable SPDownloadModel *)downloadModelForSongId:(NSString *)songId {
    return self.downloadsBySongId[songId ?: @""];
}

- (NSArray<SPDownloadModel *> *)allDownloads {
    NSArray<SPDownloadModel *> *all = self.downloadsBySongId.allValues;
    return [all sortedArrayUsingComparator:^NSComparisonResult(SPDownloadModel *a, SPDownloadModel *b) {
        if (a.updatedAt > b.updatedAt) return NSOrderedAscending;
        if (a.updatedAt < b.updatedAt) return NSOrderedDescending;
        return NSOrderedSame;
    }];
}

#pragma mark - Download Actions

- (void)enqueueSong:(SPSongModel *)song {
    if (song.songId.length == 0) return;

    if ([self localAudioFilePathForSongId:song.songId]) {
        [SPToastView showMessage:@"该歌曲已下载，支持离线播放"];
        return;
    }

    NSString *uid = [self currentUserId];
    SPDownloadModel *model = self.downloadsBySongId[song.songId];
    if (!model) {
        model = [[SPDownloadModel alloc] init];
        model.downloadId = [NSString stringWithFormat:@"%@_%@", uid, song.songId];
        model.userId = uid;
        model.songId = song.songId;
        model.createdAt = [[NSDate date] timeIntervalSince1970];
    }
    model.song = song;
    model.status = SPDownloadStatusWaiting;
    model.errorMessage = nil;
    model.updatedAt = [[NSDate date] timeIntervalSince1970];
    self.downloadsBySongId[song.songId] = model;
    [[SPDatabaseManager sharedManager] saveDownload:model];
    [self notifyUpdate];

    __weak typeof(self) weakSelf = self;
    [[SPMusicService sharedService] fetchAudioURLForSong:song completion:^(NSString * _Nullable audioURL, SPSongPlayability playability, NSString * _Nullable sourceHint) {
        if (audioURL.length == 0) {
            model.status = SPDownloadStatusFailed;
            model.errorMessage = sourceHint ?: @"暂无可下载音频链接";
            model.updatedAt = [[NSDate date] timeIntervalSince1970];
            [[SPDatabaseManager sharedManager] saveDownload:model];
            [weakSelf notifyUpdate];
            [SPToastView showMessage:model.errorMessage];
            return;
        }
        NSURL *url = [NSURL URLWithString:audioURL];
        if (!url) return;

        NSURLSessionDownloadTask *task = [weakSelf.downloadSession downloadTaskWithURL:url];
        weakSelf.tasksBySongId[song.songId] = task;
        weakSelf.songIdByTaskId[@(task.taskIdentifier)] = song.songId;
        model.status = SPDownloadStatusDownloading;
        model.updatedAt = [[NSDate date] timeIntervalSince1970];
        [[SPDatabaseManager sharedManager] saveDownload:model];
        [weakSelf notifyUpdate];
        [task resume];
        [SPToastView showMessage:[NSString stringWithFormat:@"开始下载「%@」", song.title]];
    }];
}

- (void)pauseDownloadForSongId:(NSString *)songId {
    NSURLSessionDownloadTask *task = self.tasksBySongId[songId];
    SPDownloadModel *model = self.downloadsBySongId[songId];
    if (!task || !model) return;

    __weak typeof(self) weakSelf = self;
    [task cancelByProducingResumeData:^(NSData * _Nullable resumeData) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (resumeData.length > 0) {
                NSString *rel = [NSString stringWithFormat:@"Downloads/%@.resume", songId];
                NSString *full = [[weakSelf documentsDirectory] stringByAppendingPathComponent:rel];
                [resumeData writeToFile:full atomically:YES];
                model.resumeDataPath = rel;
            }
            model.status = SPDownloadStatusPaused;
            model.updatedAt = [[NSDate date] timeIntervalSince1970];
            [weakSelf.tasksBySongId removeObjectForKey:songId];
            [[SPDatabaseManager sharedManager] saveDownload:model];
            [weakSelf notifyUpdate];
        });
    }];
}

- (void)resumeDownloadForSongId:(NSString *)songId {
    SPDownloadModel *model = self.downloadsBySongId[songId];
    if (!model) return;

    if (model.resumeDataPath.length > 0) {
        NSString *full = [[self documentsDirectory] stringByAppendingPathComponent:model.resumeDataPath];
        NSData *resumeData = [NSData dataWithContentsOfFile:full];
        if (resumeData.length > 0) {
            NSURLSessionDownloadTask *task = [self.downloadSession downloadTaskWithResumeData:resumeData];
            self.tasksBySongId[songId] = task;
            self.songIdByTaskId[@(task.taskIdentifier)] = songId;
            model.status = SPDownloadStatusDownloading;
            model.updatedAt = [[NSDate date] timeIntervalSince1970];
            [[SPDatabaseManager sharedManager] saveDownload:model];
            [self notifyUpdate];
            [task resume];
            return;
        }
    }
    if (model.song) {
        [self enqueueSong:model.song];
    }
}

- (void)deleteDownloadForSongId:(NSString *)songId {
    if (songId.length == 0) return;
    NSURLSessionDownloadTask *task = self.tasksBySongId[songId];
    if (task) {
        [task cancel];
        [self.tasksBySongId removeObjectForKey:songId];
    }
    SPDownloadModel *model = self.downloadsBySongId[songId];
    if (model.relativeFilePath.length > 0) {
        NSString *full = [[self documentsDirectory] stringByAppendingPathComponent:model.relativeFilePath];
        [[NSFileManager defaultManager] removeItemAtPath:full error:nil];
    }
    if (model.resumeDataPath.length > 0) {
        NSString *full = [[self documentsDirectory] stringByAppendingPathComponent:model.resumeDataPath];
        [[NSFileManager defaultManager] removeItemAtPath:full error:nil];
    }
    [self.downloadsBySongId removeObjectForKey:songId];
    [[SPDatabaseManager sharedManager] deleteDownloadForSongId:songId userId:[self currentUserId] completion:nil];
    [self notifyUpdate];
}

#pragma mark - NSURLSessionDownloadDelegate

- (void)URLSession:(NSURLSession *)session
      downloadTask:(NSURLSessionDownloadTask *)downloadTask
      didWriteData:(int64_t)bytesWritten
 totalBytesWritten:(int64_t)totalBytesWritten
totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite {
    NSString *songId = self.songIdByTaskId[@(downloadTask.taskIdentifier)];
    SPDownloadModel *model = self.downloadsBySongId[songId ?: @""];
    if (!model) return;

    model.downloadedBytes = totalBytesWritten;
    model.totalBytes = totalBytesExpectedToWrite;
    if (totalBytesExpectedToWrite > 0) {
        model.progress = (double)totalBytesWritten / (double)totalBytesExpectedToWrite;
    }

    NSTimeInterval now = CACurrentMediaTime();
    NSTimeInterval last = [self.lastProgressNotifyTime[songId] doubleValue];
    if (now - last >= 0.2) {
        self.lastProgressNotifyTime[songId] = @(now);
        [self notifyUpdate];
    }
}

- (void)URLSession:(NSURLSession *)session
      downloadTask:(NSURLSessionDownloadTask *)downloadTask
didFinishDownloadingToURL:(NSURL *)location {
    NSString *songId = self.songIdByTaskId[@(downloadTask.taskIdentifier)];
    SPDownloadModel *model = self.downloadsBySongId[songId ?: @""];
    if (!model) return;

    // 保留真实扩展名（.m4a / .mp3），避免 AVPlayer 报 -12848 解码错误
    NSString *urlExt = downloadTask.originalRequest.URL.pathExtension.lowercaseString;
    NSString *ext = (urlExt.length >= 2 && urlExt.length <= 4) ? urlExt : @"mp3";
    NSString *relPath = [NSString stringWithFormat:@"Downloads/%@.%@", songId, ext];
    NSString *destPath = [[self documentsDirectory] stringByAppendingPathComponent:relPath];

    NSFileManager *fm = [NSFileManager defaultManager];
    [fm removeItemAtPath:destPath error:nil];
    NSError *moveErr = nil;
    BOOL moved = [fm moveItemAtURL:location toURL:[NSURL fileURLWithPath:destPath] error:&moveErr];

    [self.tasksBySongId removeObjectForKey:songId];
    [self.songIdByTaskId removeObjectForKey:@(downloadTask.taskIdentifier)];

    if (moved) {
        model.relativeFilePath = relPath;
        model.resumeDataPath = nil;
        model.progress = 1.0;
        model.status = SPDownloadStatusCompleted;
        model.errorMessage = nil;
        [SPToastView showMessage:[NSString stringWithFormat:@"已下载「%@」", model.song.title ?: @"歌曲"]];
    } else {
        model.status = SPDownloadStatusFailed;
        model.errorMessage = moveErr.localizedDescription ?: @"保存文件失败";
    }
    model.updatedAt = [[NSDate date] timeIntervalSince1970];
    [[SPDatabaseManager sharedManager] saveDownload:model];
    [self notifyUpdate];
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    NSString *songId = self.songIdByTaskId[@(task.taskIdentifier)];
    if (!songId) return;
    [self.songIdByTaskId removeObjectForKey:@(task.taskIdentifier)];
    [self.tasksBySongId removeObjectForKey:songId];

    if (!error || error.code == NSURLErrorCancelled) {
        return;
    }
    SPDownloadModel *model = self.downloadsBySongId[songId];
    if (model) {
        model.status = SPDownloadStatusFailed;
        model.errorMessage = error.localizedDescription ?: @"下载失败";
        model.updatedAt = [[NSDate date] timeIntervalSince1970];
        [[SPDatabaseManager sharedManager] saveDownload:model];
        [self notifyUpdate];
    }
}

- (void)notifyUpdate {
    [[NSNotificationCenter defaultCenter] postNotificationName:SPDownloadDidUpdateNotification object:self];
}

@end
