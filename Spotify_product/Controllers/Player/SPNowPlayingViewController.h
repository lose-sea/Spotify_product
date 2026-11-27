//
//  SPNowPlayingViewController.h
//  Spotify_MusicPlayer
//
//  Spotify 原版可滚动完整播放器（严格对照 UI_SPEC.md 6.4 节）：
//  - 首屏封面主色渐变背景 + 273x273 专辑封面 + 歌名/艺人/收藏/下载 + 进度条 + 5 控按钮
//  - 向下滚动：歌词预览卡片（实时高亮当前行 + 「显示歌词」按钮）+ 关于艺人卡片
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPNowPlayingViewController : UIViewController
@end

NS_ASSUME_NONNULL_END
