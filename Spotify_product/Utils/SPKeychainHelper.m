//
//  SPKeychainHelper.m
//  Spotify_MusicPlayer
//

#import "SPKeychainHelper.h"
#import <Security/Security.h>

static NSString * const kSPKeychainService = @"com.spotify.musicplayer.auth";

@implementation SPKeychainHelper

+ (NSMutableDictionary *)baseQueryForKey:(NSString *)key {
    return [@{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: kSPKeychainService,
        (__bridge id)kSecAttrAccount: key
    } mutableCopy];
}

+ (BOOL)saveString:(NSString *)value forKey:(NSString *)key {
    if (key.length == 0 || !value) {
        return NO;
    }
    NSData *data = [value dataUsingEncoding:NSUTF8StringEncoding];
    NSMutableDictionary *query = [self baseQueryForKey:key];
    SecItemDelete((__bridge CFDictionaryRef)query);
    query[(__bridge id)kSecValueData] = data;
    query[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleAfterFirstUnlock;
    OSStatus status = SecItemAdd((__bridge CFDictionaryRef)query, NULL);
    return status == errSecSuccess;
}

+ (nullable NSString *)loadStringForKey:(NSString *)key {
    if (key.length == 0) {
        return nil;
    }
    NSMutableDictionary *query = [self baseQueryForKey:key];
    query[(__bridge id)kSecReturnData] = @YES;
    query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;

    CFTypeRef result = NULL;
    OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
    if (status == errSecSuccess && result != NULL) {
        NSData *data = (__bridge_transfer NSData *)result;
        return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    }
    return nil;
}

+ (BOOL)deleteValueForKey:(NSString *)key {
    if (key.length == 0) {
        return NO;
    }
    NSMutableDictionary *query = [self baseQueryForKey:key];
    OSStatus status = SecItemDelete((__bridge CFDictionaryRef)query);
    return (status == errSecSuccess || status == errSecItemNotFound);
}

@end
