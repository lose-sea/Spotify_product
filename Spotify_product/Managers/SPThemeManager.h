//
//  SPThemeManager.h
//  Spotify_MusicPlayer
//
//  全局主题管理器（方案 A · 系统原生动态色 + 封面取色）
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPThemeManager : NSObject

+ (instancetype)sharedManager;

@property (nonatomic, assign, readonly) BOOL isDarkMode;

- (void)applyThemeToWindow:(UIWindow *)window;
- (void)toggleTheme;

/// 从封面图片提取主色（供歌单详情 / Now Playing / MiniPlayer / 歌词页共用）
+ (UIColor *)dominantColorFromImage:(nullable UIImage *)image;

@end

NS_ASSUME_NONNULL_END
