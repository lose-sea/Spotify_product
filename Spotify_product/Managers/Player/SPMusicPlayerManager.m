//
//  SPMusicPlayerManager.m
//  Spotify_MusicPlayer
//

#import "SPMusicPlayerManager.h"
#import "SPConstants.h"
#import "SPMusicService.h"
#import "SPDownloadManager.h"
#import "SPDatabaseManager.h"
#import "SPUserService.h"
#import "SPThemeManager.h"
#import "UIImageView+SPCover.h"
#import "SPToastView.h"
#import <AVFoundation/AVFoundation.h>
#import <MediaPlayer/MediaPlayer.h>
#import <SDWebImage/SDWebImage.h>

static void *kSPPlayerItemStatusContext = &kSPPlayerItemStatusContext;

@interface SPMusicPlayerManager ()

@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong, nullable) AVPlayerItem *currentItem;
@property (nonatomic, strong, nullable) id timeObserverToken;
@property (nonatomic, assign) NSUInteger playRequestGeneration;

@property (nonatomic, strong, readwrite, nullable) SPSongModel *currentSong;
@property (nonatomic, strong) NSMutableArray<SPSongModel *> *mutableQueue;
@property (nonatomic, assign, readwrite) NSInteger currentIndex;
@property (nonatomic, assign, readwrite) SPPlayerState state;
@property (nonatomic, assign, readwrite) SPPlayerPlayMode playMode;
@property (nonatomic, assign, readwrite) NSTimeInterval currentTime;
@property (nonatomic, assign, readwrite) NSTimeInterval duration;
@property (nonatomic, copy, readwrite, nullable) NSString *playbackSourceHint;
@property (nonatomic, strong, readwrite, nullable) UIImage *currentCoverImage;
@property (nonatomic, strong, readwrite) UIColor *currentDominantColor;

@end

@implementation SPMusicPlayerManager

+ (instancetype)sharedManager {
    static SPMusicPlayerManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPMusicPlayerManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _player = [[AVPlayer alloc] init];
        _mutableQueue = [NSMutableArray array];
        _currentIndex = -1;
        _state = SPPlayerStateIdle;
        _playMode = SPPlayerPlayModeSequence;
        _currentDominantColor = [UIColor colorWithRed:21.0/255.0 green:82.0/255.0 blue:64.0/255.0 alpha:1.0];

        [self setupPeriodicTimeObserver];
    }
    return self;
}

- (void)dealloc {
    [self detachCurrentItemObservers];
    if (self.timeObserverToken) {
        [self.player removeTimeObserver:self.timeObserverToken];
        self.timeObserverToken = nil;
    }
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (NSArray<SPSongModel *> *)queue {
    return [self.mutableQueue copy];
}

- (CGFloat)progress {
    if (self.duration <= 0.1) return 0.0;
    return MIN(1.0, MAX(0.0, self.currentTime / self.duration));
}

#pragma mark - AudioSession & Remote Commands

- (void)setupAudioSessionAndRemoteCommands {
    AVAudioSession *session = [AVAudioSession sharedInstance];
    NSError *err = nil;
    [session setCategory:AVAudioSessionCategoryPlayback mode:AVAudioSessionModeDefault options:0 error:&err];
    [session setActive:YES error:&err];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleAudioInterruption:)
                                                 name:AVAudioSessionInterruptionNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleRouteChange:)
                                                 name:AVAudioSessionRouteChangeNotification
                                               object:nil];

    MPRemoteCommandCenter *cmd = [MPRemoteCommandCenter sharedCommandCenter];
    __weak typeof(self) weakSelf = self;
    [cmd.playCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(MPRemoteCommandEvent * _Nonnull event) {
        [weakSelf play];
        return MPRemoteCommandHandlerStatusSuccess;
    }];
    [cmd.pauseCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(MPRemoteCommandEvent * _Nonnull event) {
        [weakSelf pause];
        return MPRemoteCommandHandlerStatusSuccess;
    }];
    [cmd.togglePlayPauseCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(MPRemoteCommandEvent * _Nonnull event) {
        [weakSelf togglePlayPause];
        return MPRemoteCommandHandlerStatusSuccess;
    }];
    [cmd.nextTrackCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(MPRemoteCommandEvent * _Nonnull event) {
        [weakSelf playNext];
        return MPRemoteCommandHandlerStatusSuccess;
    }];
    [cmd.previousTrackCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(MPRemoteCommandEvent * _Nonnull event) {
        [weakSelf playPrevious];
        return MPRemoteCommandHandlerStatusSuccess;
    }];
    [cmd.changePlaybackPositionCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(MPRemoteCommandEvent * _Nonnull event) {
        MPChangePlaybackPositionCommandEvent *posEvent = (MPChangePlaybackPositionCommandEvent *)event;
        [weakSelf seekToTime:posEvent.positionTime];
        return MPRemoteCommandHandlerStatusSuccess;
    }];
}

- (void)handleAudioInterruption:(NSNotification *)note {
    NSUInteger type = [note.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue];
    if (type == AVAudioSessionInterruptionTypeBegan) {
        [self pause];
    } else if (type == AVAudioSessionInterruptionTypeEnded) {
        NSUInteger opt = [note.userInfo[AVAudioSessionInterruptionOptionKey] unsignedIntegerValue];
        if (opt & AVAudioSessionInterruptionOptionShouldResume) {
            [self play];
        }
    }
}

- (void)handleRouteChange:(NSNotification *)note {
    NSUInteger reason = [note.userInfo[AVAudioSessionRouteChangeReasonKey] unsignedIntegerValue];
    if (reason == AVAudioSessionRouteChangeReasonOldDeviceUnavailable) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self pause];
        });
    }
}

#pragma mark - Periodic Time Observer

- (void)setupPeriodicTimeObserver {
    __weak typeof(self) weakSelf = self;
    CMTime interval = CMTimeMakeWithSeconds(0.25, NSEC_PER_SEC);
    self.timeObserverToken = [self.player addPeriodicTimeObserverForInterval:interval
                                                                       queue:dispatch_get_main_queue()
                                                                  usingBlock:^(CMTime time) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || !strongSelf.currentItem) return;
        NSTimeInterval cur = CMTimeGetSeconds(time);
        if (!isnan(cur) && !isinf(cur)) {
            strongSelf.currentTime = MAX(0, cur);
        }
        NSTimeInterval dur = CMTimeGetSeconds(strongSelf.currentItem.duration);
        if (!isnan(dur) && !isinf(dur) && dur > 0.5) {
            strongSelf.duration = dur;
        }
        [[NSNotificationCenter defaultCenter] postNotificationName:SPPlayerProgressDidChangeNotification object:strongSelf];
    }];
}

#pragma mark - Playback Control

- (void)preloadInitialSongIfIdle:(SPSongModel *)song {
    if (self.currentSong || !song) return;
    self.currentSong = song;
    self.mutableQueue = [NSMutableArray arrayWithObject:song];
    self.currentIndex = 0;
    self.duration = song.duration > 0 ? song.duration : 240.0;
    self.currentTime = 0;
    self.playbackSourceHint = @"iPhone 扬声器";
    [self loadCoverImageForSong:song];
    [self postSongChanged];
}

- (void)playSong:(SPSongModel *)song inQueue:(nullable NSArray<SPSongModel *> *)queue {
    if (!song) return;
    if (queue.count > 0) {
        self.mutableQueue = [queue mutableCopy];
        NSInteger idx = NSNotFound;
        for (NSInteger i = 0; i < (NSInteger)self.mutableQueue.count; i++) {
            if ([self.mutableQueue[i].songId isEqualToString:song.songId]) {
                idx = i;
                break;
            }
        }
        if (idx == NSNotFound) {
            [self.mutableQueue insertObject:song atIndex:0];
            idx = 0;
        }
        self.currentIndex = idx;
    } else {
        NSInteger existingIdx = NSNotFound;
        for (NSInteger i = 0; i < (NSInteger)self.mutableQueue.count; i++) {
            if ([self.mutableQueue[i].songId isEqualToString:song.songId]) {
                existingIdx = i;
                break;
            }
        }
        if (existingIdx != NSNotFound) {
            self.currentIndex = existingIdx;
        } else {
            [self.mutableQueue insertObject:song atIndex:0];
            self.currentIndex = 0;
        }
    }
    [self startPlayingSong:song];
}

- (void)playAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.mutableQueue.count) return;
    self.currentIndex = index;
    [self startPlayingSong:self.mutableQueue[index]];
}

- (void)startPlayingSong:(SPSongModel *)song {
    self.playRequestGeneration += 1;
    NSUInteger gen = self.playRequestGeneration;

    self.currentSong = song;
    self.currentTime = 0;
    self.duration = song.duration > 0 ? song.duration : 0;
    self.state = SPPlayerStateLoading;
    self.playbackSourceHint = @"正在加载音频...";
    [self loadCoverImageForSong:song];
    [self postSongChanged];
    [self postStateChanged];

    // 写入播放历史（WCDB）
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    [[SPDatabaseManager sharedManager] recordPlaySong:song forUserId:uid];

    // 1. 优先检查本地离线文件
    NSString *localPath = [[SPDownloadManager sharedManager] localAudioFilePathForSongId:song.songId];
    if (localPath.length > 0) {
        self.playbackSourceHint = @"离线播放";
        [self loadPlayerWithURL:[NSURL fileURLWithPath:localPath]];
        return;
    }

    // 2. 在线获取音频直链（网易云优先，自动兜底 iTunes 30s）
    __weak typeof(self) weakSelf = self;
    [[SPMusicService sharedService] fetchAudioURLForSong:song completion:^(NSString * _Nullable audioURL, SPSongPlayability playability, NSString * _Nullable sourceHint) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || strongSelf.playRequestGeneration != gen) return;

        song.playability = playability;
        if (audioURL.length == 0) {
            strongSelf.state = SPPlayerStateFailed;
            strongSelf.playbackSourceHint = sourceHint ?: @"暂无版权，无法播放";
            [strongSelf postStateChanged];
            [SPToastView showMessage:strongSelf.playbackSourceHint];
            return;
        }
        strongSelf.playbackSourceHint = sourceHint ?: @"在线播放";
        [strongSelf loadPlayerWithURL:[NSURL URLWithString:audioURL]];
    }];
}

- (void)loadPlayerWithURL:(NSURL *)url {
    if (!url) return;
    [self detachCurrentItemObservers];

    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:url];
    self.currentItem = item;
    [item addObserver:self forKeyPath:@"status" options:NSKeyValueObservingOptionNew context:kSPPlayerItemStatusContext];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleItemDidPlayToEnd:)
                                                 name:AVPlayerItemDidPlayToEndTimeNotification
                                               object:item];

    [self.player replaceCurrentItemWithPlayerItem:item];
    [self.player play];
    self.state = SPPlayerStatePlaying;
    [self postStateChanged];
    [self updateNowPlayingInfoCenter];
}

- (void)detachCurrentItemObservers {
    if (self.currentItem) {
        @try {
            [self.currentItem removeObserver:self forKeyPath:@"status" context:kSPPlayerItemStatusContext];
        } @catch (__unused NSException *e) {}
        [[NSNotificationCenter defaultCenter] removeObserver:self
                                                        name:AVPlayerItemDidPlayToEndTimeNotification
                                                      object:self.currentItem];
        self.currentItem = nil;
    }
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSKeyValueChangeKey,id> *)change
                       context:(void *)context {
    if (context != kSPPlayerItemStatusContext) {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        return;
    }
    AVPlayerItem *item = (AVPlayerItem *)object;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (item != self.currentItem) return;
        if (item.status == AVPlayerItemStatusReadyToPlay) {
            NSTimeInterval dur = CMTimeGetSeconds(item.duration);
            if (!isnan(dur) && !isinf(dur) && dur > 0.5) {
                self.duration = dur;
            }
            if (self.state == SPPlayerStateLoading) {
                self.state = SPPlayerStatePlaying;
            }
            [self postStateChanged];
            [self updateNowPlayingInfoCenter];
        } else if (item.status == AVPlayerItemStatusFailed) {
            self.state = SPPlayerStateFailed;
            self.playbackSourceHint = @"播放失败，请切换歌曲";
            [self postStateChanged];
            [SPToastView showMessage:@"音频加载失败"];
        }
    });
}

- (void)handleItemDidPlayToEnd:(NSNotification *)note {
    if (self.playMode == SPPlayerPlayModeRepeatOne) {
        [self seekToTime:0];
        [self play];
    } else {
        [self playNext];
    }
}

- (void)togglePlayPause {
    if (self.state == SPPlayerStatePlaying) {
        [self pause];
    } else if (self.state == SPPlayerStatePaused) {
        [self play];
    } else if (self.currentSong) {
        [self startPlayingSong:self.currentSong];
    }
}

- (void)play {
    if (!self.currentItem && self.currentSong) {
        [self startPlayingSong:self.currentSong];
        return;
    }
    [self.player play];
    self.state = SPPlayerStatePlaying;
    [self postStateChanged];
    [self updateNowPlayingInfoCenter];
}

- (void)pause {
    [self.player pause];
    if (self.state != SPPlayerStateIdle) {
        self.state = SPPlayerStatePaused;
        [self postStateChanged];
        [self updateNowPlayingInfoCenter];
    }
}

- (void)playNext {
    if (self.mutableQueue.count == 0) return;
    if (self.playMode == SPPlayerPlayModeShuffle && self.mutableQueue.count > 1) {
        NSInteger next = self.currentIndex;
        while (next == self.currentIndex) {
            next = arc4random_uniform((uint32_t)self.mutableQueue.count);
        }
        [self playAtIndex:next];
    } else {
        NSInteger next = (self.currentIndex + 1) % self.mutableQueue.count;
        [self playAtIndex:next];
    }
}

- (void)playPrevious {
    if (self.mutableQueue.count == 0) return;
    if (self.currentTime > 4.0) {
        [self seekToTime:0];
        return;
    }
    NSInteger prev = (self.currentIndex - 1 + self.mutableQueue.count) % self.mutableQueue.count;
    [self playAtIndex:prev];
}

- (void)seekToTime:(NSTimeInterval)seconds {
    if (!self.currentItem) return;
    NSTimeInterval clamped = MAX(0, MIN(seconds, self.duration > 0 ? self.duration : seconds));
    CMTime target = CMTimeMakeWithSeconds(clamped, NSEC_PER_SEC);
    __weak typeof(self) weakSelf = self;
    [self.player seekToTime:target toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero completionHandler:^(BOOL finished) {
        weakSelf.currentTime = clamped;
        [weakSelf updateNowPlayingInfoCenter];
        [[NSNotificationCenter defaultCenter] postNotificationName:SPPlayerProgressDidChangeNotification object:weakSelf];
    }];
}

- (void)cyclePlayMode {
    self.playMode = (self.playMode + 1) % 3;
    NSString *msg = @"顺序循环";
    if (self.playMode == SPPlayerPlayModeShuffle) msg = @"随机播放";
    else if (self.playMode == SPPlayerPlayModeRepeatOne) msg = @"单曲循环";
    [SPToastView showMessage:msg];
    [[NSNotificationCenter defaultCenter] postNotificationName:SPPlayerModeDidChangeNotification object:self];
}

- (void)enqueueNext:(SPSongModel *)song {
    if (!song) return;
    NSInteger insertIdx = MIN((NSInteger)self.mutableQueue.count, MAX(0, self.currentIndex + 1));
    [self.mutableQueue insertObject:song atIndex:insertIdx];
    [SPToastView showMessage:[NSString stringWithFormat:@"已将「%@」加入下一首播放", song.title]];
}

- (void)removeSongAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.mutableQueue.count || index == self.currentIndex) return;
    [self.mutableQueue removeObjectAtIndex:index];
    if (index < self.currentIndex) {
        self.currentIndex -= 1;
    }
}

#pragma mark - Cover & Dominant Color & Lock Screen

- (void)loadCoverImageForSong:(SPSongModel *)song {
    NSURL *url = [UIImageView sp_normalizedCoverURLFromString:song.coverURL dimension:600];
    if (!url) {
        self.currentCoverImage = nil;
        self.currentDominantColor = [UIColor colorWithRed:21.0/255.0 green:82.0/255.0 blue:64.0/255.0 alpha:1.0];
        return;
    }
    NSString *targetSongId = song.songId;
    __weak typeof(self) weakSelf = self;
    [[SDWebImageManager sharedManager] loadImageWithURL:url
                                                options:SDWebImageRetryFailed
                                               progress:nil
                                              completed:^(UIImage * _Nullable image, NSData * _Nullable data, NSError * _Nullable error, SDImageCacheType cacheType, BOOL finished, NSURL * _Nullable imageURL) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || !image || ![strongSelf.currentSong.songId isEqualToString:targetSongId]) return;
        strongSelf.currentCoverImage = image;
        strongSelf.currentDominantColor = [SPThemeManager dominantColorFromImage:image];
        [strongSelf postSongChanged];
        [strongSelf updateNowPlayingInfoCenter];
    }];
}

- (void)updateNowPlayingInfoCenter {
    if (!self.currentSong) return;
    NSMutableDictionary *info = [NSMutableDictionary dictionary];
    info[MPMediaItemPropertyTitle] = self.currentSong.title ?: @"";
    info[MPMediaItemPropertyArtist] = self.currentSong.artistName ?: @"";
    if (self.currentSong.albumName.length > 0) {
        info[MPMediaItemPropertyAlbumTitle] = self.currentSong.albumName;
    }
    info[MPMediaItemPropertyPlaybackDuration] = @(self.duration);
    info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = @(self.currentTime);
    info[MPNowPlayingInfoPropertyPlaybackRate] = (self.state == SPPlayerStatePlaying) ? @1.0 : @0.0;
    if (self.currentCoverImage) {
        UIImage *img = self.currentCoverImage;
        MPMediaItemArtwork *artwork = [[MPMediaItemArtwork alloc] initWithBoundsSize:img.size requestHandler:^UIImage * _Nonnull(CGSize size) {
            return img;
        }];
        info[MPMediaItemPropertyArtwork] = artwork;
    }
    [MPNowPlayingInfoCenter defaultCenter].nowPlayingInfo = info;
}

- (void)postSongChanged {
    [[NSNotificationCenter defaultCenter] postNotificationName:SPPlayerSongDidChangeNotification object:self];
}

- (void)postStateChanged {
    [[NSNotificationCenter defaultCenter] postNotificationName:SPPlayerStateDidChangeNotification object:self];
}

@end
