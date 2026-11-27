//
//  SPConstants.h
//  Spotify_MusicPlayer
//
//  全局基础常量：品牌绿、常用间距、圆角、控件高度、通知名与存储键。
//

#import <UIKit/UIKit.h>

/// Spotify 品牌绿 (#1DB954)，不随深浅主题变化
static inline UIColor *SPBrandGreenColor(void) {
    return [UIColor colorWithRed:29.0 / 255.0
                           green:185.0 / 255.0
                            blue:84.0 / 255.0
                           alpha:1.0];
}

/// 布局间距常量
static const CGFloat SPPageHorizontalMargin = 16.0;
static const CGFloat SPCardCornerRadius     = 4.0;
static const CGFloat SPMiniPlayerHeight     = 56.0;
static const CGFloat SPChipHeight           = 28.0;
static const CGFloat SPChipSpacing          = 8.0;

/// UserDefaults Keys
static NSString * const SPThemeStyleStorageKey = @"sp_user_interface_style_is_light";
static NSString * const SPDBSchemaVersionKey   = @"sp_db_schema_version";

/// 全局通知名
static NSString * const SPPlayerSongDidChangeNotification     = @"SPPlayerSongDidChangeNotification";
static NSString * const SPPlayerStateDidChangeNotification    = @"SPPlayerStateDidChangeNotification";
static NSString * const SPPlayerProgressDidChangeNotification = @"SPPlayerProgressDidChangeNotification";
static NSString * const SPPlayerModeDidChangeNotification     = @"SPPlayerModeDidChangeNotification";
static NSString * const SPDownloadDidUpdateNotification       = @"SPDownloadDidUpdateNotification";
static NSString * const SPLibraryDidUpdateNotification        = @"SPLibraryDidUpdateNotification";
static NSString * const SPFavoritesDidUpdateNotification      = @"SPFavoritesDidUpdateNotification";
static NSString * const SPNetworkSourceDidChangeNotification  = @"SPNetworkSourceDidChangeNotification";
