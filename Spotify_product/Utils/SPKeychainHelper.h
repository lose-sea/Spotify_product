//
//  SPKeychainHelper.h
//  Spotify_MusicPlayer
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPKeychainHelper : NSObject

+ (BOOL)saveString:(NSString *)value forKey:(NSString *)key;
+ (nullable NSString *)loadStringForKey:(NSString *)key;
+ (BOOL)deleteValueForKey:(NSString *)key;

@end

NS_ASSUME_NONNULL_END
