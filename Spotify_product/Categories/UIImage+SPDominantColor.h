//
//  UIImage+SPDominantColor.h
//  Spotify_MusicPlayer
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UIImage (SPDominantColor)

/// 提取图片主色（8x8 缩略图采样 + 适度提饱和度，适配 Spotify 渐变背景）
- (UIColor *)sp_dominantColor;

@end

NS_ASSUME_NONNULL_END
