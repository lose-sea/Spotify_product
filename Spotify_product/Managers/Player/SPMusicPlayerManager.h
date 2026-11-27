//
//  SPMusicPlayerManager.h
//  Spotify_MusicPlayer
//
//  全局唯一音频播放引擎（AVPlayer + 队列 + 播放模式 + 后台音频会话 + 锁屏控制 + 离线优先）
//

#import <UIKit/UIKit.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SPPlayerState) {
    SPPlayerStateIdle    = 0,
    SPPlayerStateLoading = 1,
    SPPlayerStatePlaying = 2,
    SPPlayerStatePaused  = 3,
    SPPlayerStateFailed  = 4,
};

typedef NS_ENUM(NSInteger, SPPlayerPlayMode) {
    SPPlayerPlayModeSequence  = 0, // 顺序循环
    SPPlayerPlayModeShuffle   = 1, // 随机播放
    SPPlayerPlayModeRepeatOne = 2, // 单曲循环
};

@interface SPMusicPlayerManager : NSObject

+ (instancetype)sharedManager;

@property (nonatomic, strong, readonly, nullable) SPSongModel *currentSong;
@property (nonatomic, copy, readonly) NSArray<SPSongModel *> *queue;
@property (nonatomic, assign, readonly) NSInteger currentIndex;
@property (nonatomic, assign, readonly) SPPlayerState state;
@property (nonatomic, assign, readonly) SPPlayerPlayMode playMode;
@property (nonatomic, assign, readonly) NSTimeInterval currentTime;
@property (nonatomic, assign, readonly) NSTimeInterval duration;
@property (nonatomic, assign, readonly) CGFloat progress;
@property (nonatomic, copy, readonly, nullable) NSString *playbackSourceHint; // 如「离线播放」「完整 320kbps」「iTunes 30s 试听」
@property (nonatomic, strong, readonly, nullable) UIImage *currentCoverImage;
@property (nonatomic, strong, readonly) UIColor *currentDominantColor;

/// 启动时配置 AVAudioSession 与 MPRemoteCommandCenter
- (void)setupAudioSessionAndRemoteCommands;

/// 播放指定歌曲并替换播放队列
- (void)playSong:(SPSongModel *)song inQueue:(nullable NSArray<SPSongModel *> *)queue;

/// 播放队列中的指定下标
- (void)playAtIndex:(NSInteger)index;

/// 暂停 / 继续切换
- (void)togglePlayPause;
- (void)play;
- (void)pause;

/// 上一首 / 下一首
- (void)playNext;
- (void)playPrevious;

/// 跳转到指定秒数
- (void)seekToTime:(NSTimeInterval)seconds;

/// 切换播放模式（顺序 -> 随机 -> 单曲循环）
- (void)cyclePlayMode;

/// 队列管理
- (void)enqueueNext:(SPSongModel *)song;
- (void)removeSongAtIndex:(NSInteger)index;

/// 仅预置默认展示歌曲（不自动出声，用于首次启动 MiniPlayer 展示）
- (void)preloadInitialSongIfIdle:(SPSongModel *)song;

@end

NS_ASSUME_NONNULL_END
