//
//  NSString+SPTime.m
//  Spotify_MusicPlayer
//

#import "NSString+SPTime.h"

@implementation NSString (SPTime)

+ (NSString *)sp_formattedTimeFromSeconds:(NSTimeInterval)seconds {
    if (isnan(seconds) || isinf(seconds) || seconds < 0) {
        return @"0:00";
    }
    NSInteger total = (NSInteger)round(seconds);
    NSInteger mins = total / 60;
    NSInteger secs = total % 60;
    return [NSString stringWithFormat:@"%ld:%02ld", (long)mins, (long)secs];
}

+ (NSString *)sp_formattedRemainingTimeFromSeconds:(NSTimeInterval)seconds {
    if (isnan(seconds) || isinf(seconds) || seconds <= 0) {
        return @"-0:00";
    }
    return [NSString stringWithFormat:@"-%@", [self sp_formattedTimeFromSeconds:seconds]];
}

@end
