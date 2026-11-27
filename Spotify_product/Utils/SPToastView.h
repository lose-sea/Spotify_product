//
//  SPToastView.h
//  Spotify_MusicPlayer
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPToastView : NSObject

/// 在当前活跃窗口上方展示轻量胶囊提示
+ (void)showMessage:(NSString *)message;

@end

NS_ASSUME_NONNULL_END
