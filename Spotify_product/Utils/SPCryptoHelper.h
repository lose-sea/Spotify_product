//
//  SPCryptoHelper.h
//  Spotify_MusicPlayer
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPCryptoHelper : NSObject

/// 生成 16 字节随机十六进制盐
+ (NSString *)generateRandomSalt;

/// 计算 SHA256(password + salt) 十六进制字符串
+ (NSString *)sha256HashForPassword:(NSString *)password salt:(NSString *)salt;

@end

NS_ASSUME_NONNULL_END
