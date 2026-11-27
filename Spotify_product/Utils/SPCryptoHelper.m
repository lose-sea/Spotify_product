//
//  SPCryptoHelper.m
//  Spotify_MusicPlayer
//

#import "SPCryptoHelper.h"
#import <CommonCrypto/CommonDigest.h>
#import <Security/Security.h>

@implementation SPCryptoHelper

+ (NSString *)generateRandomSalt {
    uint8_t bytes[16];
    int status = SecRandomCopyBytes(kSecRandomDefault, sizeof(bytes), bytes);
    if (status != errSecSuccess) {
        for (int i = 0; i < 16; i++) {
            bytes[i] = (uint8_t)arc4random_uniform(256);
        }
    }
    NSMutableString *hex = [NSMutableString stringWithCapacity:32];
    for (int i = 0; i < 16; i++) {
        [hex appendFormat:@"%02x", bytes[i]];
    }
    return [hex copy];
}

+ (NSString *)sha256HashForPassword:(NSString *)password salt:(NSString *)salt {
    NSString *combined = [NSString stringWithFormat:@"%@%@", password ?: @"", salt ?: @""];
    NSData *data = [combined dataUsingEncoding:NSUTF8StringEncoding];
    uint8_t digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
    NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) {
        [hex appendFormat:@"%02x", digest[i]];
    }
    return [hex copy];
}

@end
