//
//  NSString+SPTime.h
//  Spotify_MusicPlayer
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSString (SPTime)

/// 将秒数格式化为 "m:ss"（如 146 -> "2:26"）
+ (NSString *)sp_formattedTimeFromSeconds:(NSTimeInterval)seconds;

/// 将剩余秒数格式化为 "-m:ss"（如 158 -> "-2:38"）
+ (NSString *)sp_formattedRemainingTimeFromSeconds:(NSTimeInterval)seconds;

@end

NS_ASSUME_NONNULL_END
