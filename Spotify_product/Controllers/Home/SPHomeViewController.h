//
//  SPHomeViewController.h
//  Spotify_MusicPlayer
//
//  Spotify 原版首页：
//  - 自定义无系统导航栏顶部条（圆形头像 L + 5 个横向筛选 Chip）
//  - UICollectionView + UICollectionViewCompositionalLayout 混排多分区
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class SPHomeItem;

@interface SPHomeViewController : UIViewController

/// 点击左上角头像回调（由容器打开侧滑抽屉/账号菜单）
@property (nonatomic, copy, nullable) void (^onTapAvatar)(void);

/// 点击首页任意推荐卡片/歌单/歌曲回调（联动更新全局 MiniPlayer）
@property (nonatomic, copy, nullable) void (^onSelectItem)(SPHomeItem *item);

- (instancetype)initWithUsername:(NSString *)username;

@end

NS_ASSUME_NONNULL_END
