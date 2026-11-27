//
//  UIImageView+SPCover.m
//  Spotify_MusicPlayer
//

#import "UIImageView+SPCover.h"
#import <SDWebImage/SDWebImage.h>

@implementation UIImageView (SPCover)

+ (nullable NSURL *)sp_normalizedCoverURLFromString:(nullable NSString *)urlString dimension:(NSInteger)dimension {
    if (urlString.length == 0) {
        return nil;
    }
    NSString *normalized = [urlString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([normalized hasPrefix:@"http://"]) {
        normalized = [@"https://" stringByAppendingString:[normalized substringFromIndex:7]];
    }
    if ([normalized containsString:@"music.126.net"] && ![normalized containsString:@"param="]) {
        NSString *sep = [normalized containsString:@"?"] ? @"&" : @"?";
        normalized = [NSString stringWithFormat:@"%@%@param=%ldy%ld", normalized, sep, (long)dimension, (long)dimension];
    } else if ([normalized containsString:@"100x100bb"]) {
        NSString *target = [NSString stringWithFormat:@"%ldx%ldbb", (long)dimension, (long)dimension];
        normalized = [normalized stringByReplacingOccurrencesOfString:@"100x100bb" withString:target];
    }
    return [NSURL URLWithString:normalized];
}

- (void)sp_setCoverURL:(nullable NSString *)urlString
             dimension:(NSInteger)dimension
           placeholder:(nullable UIImage *)placeholder
            completion:(nullable void (^)(UIImage * _Nullable image))completion {
    NSURL *url = [UIImageView sp_normalizedCoverURLFromString:urlString dimension:dimension];
    if (!url) {
        if (placeholder) {
            self.image = placeholder;
        }
        if (completion) {
            completion(nil);
        }
        return;
    }
    [self sd_setImageWithURL:url
            placeholderImage:placeholder
                     options:SDWebImageRetryFailed | SDWebImageScaleDownLargeImages
                   completed:^(UIImage * _Nullable image, NSError * _Nullable error, SDImageCacheType cacheType, NSURL * _Nullable imageURL) {
        if (completion) {
            completion(image);
        }
    }];
}

@end
