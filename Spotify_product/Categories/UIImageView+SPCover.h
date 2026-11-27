//
//  UIImageView+SPCover.h
//  Spotify_MusicPlayer
//
//  统一封面加载分类：
//  - 网易云 picUrl 自动拼接 ?param=300y300 / ?param=600y600，防止加载 4.8MB 原图
//  - iTunes artworkUrl100 自动替换为 600x600bb
//  - HTTP 自动升级为 HTTPS
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UIImageView (SPCover)

/// 加载封面（dimension 如 300 或 600）
- (void)sp_setCoverURL:(nullable NSString *)urlString
             dimension:(NSInteger)dimension
           placeholder:(nullable UIImage *)placeholder
            completion:(nullable void (^)(UIImage * _Nullable image))completion;

+ (nullable NSURL *)sp_normalizedCoverURLFromString:(nullable NSString *)urlString dimension:(NSInteger)dimension;

@end

NS_ASSUME_NONNULL_END
