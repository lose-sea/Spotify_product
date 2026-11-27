//
//  SPHomeCells.h
//  Spotify_MusicPlayer
//
//  Spotify 原版首页可复用 Cell 与分区头部视图集合（全部纯代码 + Masonry）：
//  1. SPHomeShortcutCell      - 顶部 2 列快速访问卡（56pt 高）
//  2. SPHomeMediaCardCell     - 方形大封面卡片（今日推荐 / 收录专辑 / 最近播放）
//  3. SPHomeRadioCardCell     - Spotify 标志性彩色「推荐电台」卡片
//  4. SPHomeArtistCircleCell  - 正圆形艺人头像卡片
//  5. SPHomeSectionHeaderView - 22pt Bold 分区标题 + 可选右侧「显示全部」
//

#import <UIKit/UIKit.h>
#import "SPMockDataManager.h"

NS_ASSUME_NONNULL_BEGIN

@interface SPHomeShortcutCell : UICollectionViewCell
- (void)configureWithItem:(SPHomeItem *)item;
@end

@interface SPHomeMediaCardCell : UICollectionViewCell
/// showTag=YES 时在封面下方多显示一行类型标签（如「专辑」「EP」）
- (void)configureWithItem:(SPHomeItem *)item showTag:(BOOL)showTag compact:(BOOL)compact;
@end

@interface SPHomeRadioCardCell : UICollectionViewCell
- (void)configureWithItem:(SPHomeItem *)item;
@end

@interface SPHomeArtistCircleCell : UICollectionViewCell
- (void)configureWithItem:(SPHomeItem *)item;
@end

/// 「关注中」专属：单列最新发布简洁大卡片（严格对齐用户图 1）
@interface SPHomeReleaseCardCell : UICollectionViewCell
@property (nonatomic, copy, nullable) void (^onTapPlay)(void);
@property (nonatomic, copy, nullable) void (^onTapAdd)(void);
- (void)configureWithItem:(SPHomeItem *)item isAdded:(BOOL)isAdded;
@end

@interface SPHomeSectionHeaderView : UICollectionReusableView
@property (nonatomic, copy, nullable) void (^onTapAction)(void);
- (void)configureWithTitle:(NSString *)title actionText:(nullable NSString *)actionText;
@end

NS_ASSUME_NONNULL_END
