//
//  SPDownloadManager.h
//  Spotify_MusicPlayer
//
//  后台下载管理器（NSURLSessionDownloadTask + 断点续传 + 相对路径入库 + 离线校验）
//

#import <Foundation/Foundation.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SPDownloadManager : NSObject

+ (instancetype)sharedManager;

/// 启动或切换用户后加载下载记录
- (void)loadDownloadsForCurrentUser;

/// 发起下载
- (void)enqueueSong:(SPSongModel *)song;

/// 暂停下载（保存 resumeData）
- (void)pauseDownloadForSongId:(NSString *)songId;

/// 恢复或重试下载
- (void)resumeDownloadForSongId:(NSString *)songId;

/// 删除下载记录与本地音频文件
- (void)deleteDownloadForSongId:(NSString *)songId;

/// 校验本地离线音频真实存在并返回完整路径（不存在返回 nil）
- (nullable NSString *)localAudioFilePathForSongId:(NSString *)songId;

/// 查询某首歌的下载状态对象
- (nullable SPDownloadModel *)downloadModelForSongId:(NSString *)songId;

/// 当前用户的全部下载列表
- (NSArray<SPDownloadModel *> *)allDownloads;

@end

NS_ASSUME_NONNULL_END
