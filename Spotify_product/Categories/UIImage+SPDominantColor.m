//
//  UIImage+SPDominantColor.m
//  Spotify_MusicPlayer
//

#import "UIImage+SPDominantColor.h"

@implementation UIImage (SPDominantColor)

- (UIColor *)sp_dominantColor {
    CGImageRef cgImage = self.CGImage;
    if (!cgImage) {
        return [UIColor colorWithRed:21.0/255.0 green:82.0/255.0 blue:64.0/255.0 alpha:1.0];
    }

    enum { kSampleDim = 8 };
    const size_t width = kSampleDim;
    const size_t height = kSampleDim;
    const size_t bytesPerPixel = 4;
    const size_t bytesPerRow = bytesPerPixel * width;
    unsigned char rawData[kSampleDim * kSampleDim * 4];
    memset(rawData, 0, sizeof(rawData));

    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGBitmapInfo bitmapInfo = (CGBitmapInfo)kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big;
    CGContextRef context = CGBitmapContextCreate(rawData, width, height, 8, bytesPerRow, colorSpace, bitmapInfo);
    CGColorSpaceRelease(colorSpace);
    if (!context) {
        return [UIColor colorWithRed:21.0/255.0 green:82.0/255.0 blue:64.0/255.0 alpha:1.0];
    }

    CGContextDrawImage(context, CGRectMake(0, 0, width, height), cgImage);
    CGContextRelease(context);

    double totalR = 0, totalG = 0, totalB = 0, weightSum = 0;
    for (size_t i = 0; i < width * height; i++) {
        double r = rawData[i * 4 + 0] / 255.0;
        double g = rawData[i * 4 + 1] / 255.0;
        double b = rawData[i * 4 + 2] / 255.0;
        double maxC = MAX(r, MAX(g, b));
        double minC = MIN(r, MIN(g, b));
        double sat = (maxC > 0.001) ? ((maxC - minC) / maxC) : 0.0;
        // 偏向高饱和度、非过暗像素
        double w = 0.25 + sat * 1.5;
        if (maxC < 0.12) w *= 0.2;
        totalR += r * w;
        totalG += g * w;
        totalB += b * w;
        weightSum += w;
    }

    if (weightSum <= 0.0001) {
        return [UIColor colorWithRed:21.0/255.0 green:82.0/255.0 blue:64.0/255.0 alpha:1.0];
    }

    UIColor *avg = [UIColor colorWithRed:totalR / weightSum
                                   green:totalG / weightSum
                                    blue:totalB / weightSum
                                   alpha:1.0];
    CGFloat h = 0, s = 0, br = 0, a = 1;
    if ([avg getHue:&h saturation:&s brightness:&br alpha:&a]) {
        // 避免过暗或过亮，保证白色文字可读
        s = MIN(1.0, MAX(0.32, s * 1.15));
        br = MIN(0.68, MAX(0.28, br));
        return [UIColor colorWithHue:h saturation:s brightness:br alpha:1.0];
    }
    return avg;
}

@end
