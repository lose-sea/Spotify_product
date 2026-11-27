//
//  SPLyricViewController.h
//  Spotify_MusicPlayer
//
//  全屏同步歌词页（严格对照 UI_SPEC.md 6.5 节）：
//  - 纯色封面主色背景
//  - 24pt Bold 同步歌词，自动滚动当前行至上 1/3 处
//  - 点击任意歌词行跳转播放时间
//  - 底部进度条 + 剩余时间 (-m:ss) + 播放暂停按钮
//

#import <UIKit/UIKit.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SPLyricViewController : UIViewController

- (instancetype)initWithLyric:(nullable SPLyricModel *)lyric backgroundColor:(UIColor *)bgColor;

@end

NS_ASSUME_NONNULL_END
