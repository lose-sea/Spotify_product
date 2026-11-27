//
//  SPMiniPlayerView.h
//  Spotify_MusicPlayer
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPMiniPlayerView : UIView

@property (nonatomic, copy, nullable) void (^onTapExpand)(void);
@property (nonatomic, copy, nullable) void (^onTapPlayPause)(BOOL isNowPlaying);
@property (nonatomic, copy, nullable) void (^onTapAdd)(void);
@property (nonatomic, assign, readonly) BOOL isPlaying;

- (void)configureWithTitle:(NSString *)title
                    artist:(NSString *)artist
                deviceText:(NSString *)deviceText
           accentBackColor:(nullable UIColor *)accentColor;

- (void)configureWithTitle:(NSString *)title
                    artist:(NSString *)artist
                deviceText:(NSString *)deviceText
                  coverURL:(nullable NSString *)coverURL
                coverImage:(nullable UIImage *)coverImage
           accentBackColor:(nullable UIColor *)accentColor
                isFavorite:(BOOL)isFavorite;

- (void)updateProgress:(CGFloat)progress;
- (void)setPlaying:(BOOL)playing;
- (void)setFavorite:(BOOL)favorite;

@end

NS_ASSUME_NONNULL_END
