//
//  SPSearchCells.h
//  Spotify_MusicPlayer
//
//  搜索页与搜索输入态的复用 Cell 集合（严格对照真机截图 411a 与 88c8）：
//  1. SPBrowseCategoryCell   - Spotify 招牌 2 列彩色倾斜真实封面分类卡 (SDWebImage)
//  2. SPDiscoverVerticalCell - 「发现新内容」竖版真实摄影图 #标签 卡片 (SDWebImage)
//  3. SPSearchHistoryRowCell - 搜索历史行
//  4. SPSearchEntityRowCell  - 搜索结果行（专辑/艺人/歌单，带真实 48x48 或正圆头像）
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SPBrowseCategoryItem : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) UIColor *cardColor;
@property (nonatomic, strong) UIColor *artworkAccentColor;
@property (nonatomic, copy) NSString *symbolName;
@property (nonatomic, copy, nullable) NSString *coverURL;
+ (instancetype)itemWithTitle:(NSString *)title cardColor:(uint32_t)hex accent:(uint32_t)accentHex symbol:(NSString *)symbol;
@end

@interface SPSearchRecordItem : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, assign) BOOL isArtist;
@property (nonatomic, strong) UIColor *coverColor;
@property (nonatomic, copy) NSString *badgeText;
+ (instancetype)itemWithTitle:(NSString *)title subtitle:(NSString *)subtitle isArtist:(BOOL)isArtist color:(uint32_t)hex badge:(NSString *)badge;
@end

@interface SPBrowseCategoryCell : UICollectionViewCell
- (void)configureWithItem:(SPBrowseCategoryItem *)item;
@end

@interface SPDiscoverVerticalCell : UICollectionViewCell
- (void)configureWithItem:(SPBrowseCategoryItem *)item;
@end

@interface SPSearchHistoryRowCell : UITableViewCell
@property (nonatomic, copy, nullable) void (^onTapAdd)(void);
@property (nonatomic, copy, nullable) void (^onTapDelete)(void);
- (void)configureWithItem:(SPSearchRecordItem *)item showDelete:(BOOL)showDelete;
@end

@interface SPSearchEntityRowCell : UITableViewCell
- (void)configureWithTitle:(NSString *)title
                  subtitle:(NSString *)subtitle
                  coverURL:(nullable NSString *)coverURL
                  isCircle:(BOOL)isCircle;
@end

NS_ASSUME_NONNULL_END
