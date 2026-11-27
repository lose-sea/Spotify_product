//
//  SPMockDataManager.h
//  Spotify_MusicPlayer
//
//  阶段 3 首页与各模块使用的独立 Mock 数据管理器（遵守任务书第 9 节）：
//  仅用于无网络 / UI 骨架阶段展示，结构与阶段 4 真实数据模型保持一致。
//

#import <UIKit/UIKit.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

/// 首页分区展示样式
typedef NS_ENUM(NSUInteger, SPHomeSectionStyle) {
    SPHomeSectionStyleShortcutGrid = 0, // 2 列快速访问卡片（仅在用户有关注/收藏后显示）
    SPHomeSectionStyleSquareCards  = 1, // 横向方形大卡片（今日推荐 / 猜你喜欢）
    SPHomeSectionStyleRadioCards   = 2, // Spotify 特色电台卡片（推荐电台）
    SPHomeSectionStyleAlbumCards   = 3, // 带类型标签的专辑卡片（收录你喜爱歌曲的专辑）
    SPHomeSectionStyleArtistCircle = 4, // 圆形头像艺人区（你最爱的艺人）
    SPHomeSectionStyleRecentSmall  = 5, // 横向紧凑小卡片（最近播放）
    SPHomeSectionStyleReleaseCards = 6, // 「关注中」专属单列最新发布大卡片（对齐用户截图）
};

/// 首页单个展示条目
@interface SPHomeItem : NSObject

@property (nonatomic, copy) NSString *itemId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy, nullable) NSString *subtitle;
@property (nonatomic, copy, nullable) NSString *tagText;       // 如 "专辑" / "EP" / "电台" / "1首歌曲・任天堂"
@property (nonatomic, strong) UIColor *primaryColor;           // 封面主色（用于渐变/卡片底色/MiniPlayer 联动）
@property (nonatomic, strong) UIColor *secondaryColor;         // 封面辅色
@property (nonatomic, copy) NSString *symbolName;              // 占位视觉符号
@property (nonatomic, copy, nullable) NSString *badgeLetter;   // 封面装饰字母/短标
@property (nonatomic, copy, nullable) NSString *coverURL;      // 真实在线封面 URL
@property (nonatomic, copy, nullable) NSArray<NSString *> *extraCoverURLs; // 电台卡左右辅头像 URL
@property (nonatomic, strong, nullable) SPSongModel *songModel;
@property (nonatomic, strong, nullable) SPPlaylistModel *playlistModel;
@property (nonatomic, strong, nullable) SPAlbumModel *albumModel;
@property (nonatomic, strong, nullable) SPArtistModel *artistModel;

@end

/// 首页分区模型
@interface SPHomeSection : NSObject

@property (nonatomic, copy) NSString *sectionId;
@property (nonatomic, copy, nullable) NSString *title;
@property (nonatomic, copy, nullable) NSString *actionText;    // 右侧可选操作文字，如 "显示全部"
@property (nonatomic, assign) SPHomeSectionStyle style;
@property (nonatomic, copy) NSArray<SPHomeItem *> *items;

@end

@interface SPMockDataManager : NSObject

+ (instancetype)sharedManager;

/// 用户已关注/收藏的快捷条目（初始为空，不显示首页顶部 2 列小卡片；添加后自动显示）
@property (nonatomic, copy, readonly) NSArray<SPHomeItem *> *followedShortcutItems;

/// 添加一个关注/收藏条目到顶部快捷区（防重复）
- (void)addFollowedShortcutItem:(SPHomeItem *)item;

/// 判断某条目是否已加入快捷区
- (BOOL)isItemFollowed:(NSString *)itemId;

/// 根据顶部筛选 Chip 下标（0=全部, 1=音乐, 2=音乐下的关注中）返回首页分区列表
- (NSArray<SPHomeSection *> *)homeSectionsForFilterIndex:(NSInteger)filterIndex;

@end

NS_ASSUME_NONNULL_END
