//
//  SPMockDataManager.m
//  Spotify_MusicPlayer
//

#import "SPMockDataManager.h"

static UIColor *SPHex(uint32_t hex) {
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                           green:((hex >> 8) & 0xFF) / 255.0
                            blue:(hex & 0xFF) / 255.0
                           alpha:1.0];
}

@implementation SPHomeItem
@end

@implementation SPHomeSection
@end

@interface SPMockDataManager ()

@property (nonatomic, strong) NSMutableArray<SPHomeItem *> *mutableFollowedItems;

@end

@implementation SPMockDataManager

+ (instancetype)sharedManager {
    static SPMockDataManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPMockDataManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        // 初始为空：未关注/收藏前，首页顶部不显示 2 列快捷小卡片（完全对齐用户截图与原版逻辑）
        _mutableFollowedItems = [NSMutableArray array];
    }
    return self;
}

- (NSArray<SPHomeItem *> *)followedShortcutItems {
    return [self.mutableFollowedItems copy];
}

- (void)addFollowedShortcutItem:(SPHomeItem *)item {
    if (!item || [self isItemFollowed:item.itemId]) {
        return;
    }
    [self.mutableFollowedItems insertObject:item atIndex:0];
}

- (BOOL)isItemFollowed:(NSString *)itemId {
    for (SPHomeItem *item in self.mutableFollowedItems) {
        if ([item.itemId isEqualToString:itemId]) {
            return YES;
        }
    }
    return NO;
}

- (SPHomeItem *)itemWithId:(NSString *)itemId
                     title:(NSString *)title
                  subtitle:(nullable NSString *)subtitle
                   tagText:(nullable NSString *)tagText
                   primary:(uint32_t)primaryHex
                 secondary:(uint32_t)secondaryHex
                    symbol:(NSString *)symbol
                     badge:(nullable NSString *)badge {
    SPHomeItem *item = [[SPHomeItem alloc] init];
    item.itemId = itemId;
    item.title = title;
    item.subtitle = subtitle;
    item.tagText = tagText;
    item.primaryColor = SPHex(primaryHex);
    item.secondaryColor = SPHex(secondaryHex);
    item.symbolName = symbol;
    item.badgeLetter = badge;
    return item;
}

- (NSArray<SPHomeSection *> *)homeSectionsForFilterIndex:(NSInteger)filterIndex {
    // 「关注中」模式（filterIndex == 2）：仅展示已关注歌手的「最新发布」简洁大卡片（对齐图 1）
    if (filterIndex == 2) {
        SPHomeSection *releaseSection = [[SPHomeSection alloc] init];
        releaseSection.sectionId = @"following_releases";
        releaseSection.title = @"最新发布";
        releaseSection.style = SPHomeSectionStyleReleaseCards;
        releaseSection.items = @[
            [self itemWithId:@"rel_1"
                       title:@"鄧紫棋"
                    subtitle:@"任天堂・5天前"
                     tagText:@"1首歌曲・任天堂"
                     primary:0x3C473C
                   secondary:0x1E261F
                      symbol:@"opticaldisc.fill"
                       badge:@"任天堂"],
            [self itemWithId:@"rel_2"
                       title:@"鄧紫棋"
                    subtitle:@"自由的你・10月6日"
                     tagText:@"1首歌曲・自由的你"
                     primary:0x752319
                   secondary:0x3D110C
                      symbol:@"flame.fill"
                       badge:@"自由的你"],
            [self itemWithId:@"rel_3"
                       title:@"薛之謙"
                    subtitle:@"守村人・9月18日"
                     tagText:@"1首歌曲・守村人"
                     primary:0x2B3B4E
                   secondary:0x141D28
                      symbol:@"moon.stars.fill"
                       badge:@"守村人"],
        ];
        return @[releaseSection];
    }

    // 1. 猜你喜欢（对齐图 2）
    SPHomeSection *guessSection = [[SPHomeSection alloc] init];
    guessSection.sectionId = @"guess";
    guessSection.title = @"猜你喜欢";
    guessSection.style = SPHomeSectionStyleSquareCards;
    guessSection.items = @[
        [self itemWithId:@"gs_1" title:@"鄧紫棋 合辑" subtitle:@"周杰伦、孙燕姿 和 于文文" tagText:nil primary:0xC84B31 secondary:0x5A1E12 symbol:@"music.mic" badge:@"G.E.M."],
        [self itemWithId:@"gs_2" title:@"en王翊恩 合辑" subtitle:@"张远、EN 和 郭家瑋" tagText:nil primary:0x5B7B7A secondary:0x223333 symbol:@"headphones" badge:@"EN"],
        [self itemWithId:@"gs_3" title:@"陳奕迅 合辑" subtitle:@"謝安琪、林俊傑 和 孙燕姿" tagText:nil primary:0x4A5568 secondary:0x1A202C symbol:@"waveform" badge:@"Eason"],
        [self itemWithId:@"gs_4" title:@"林俊傑 合辑" subtitle:@"梁靜茹、孙燕姿 和 陳奕迅" tagText:nil primary:0x155240 secondary:0x0A2920 symbol:@"music.quarternote.3" badge:@"JJ"],
    ];

    // 2. 今日推荐（对照截图 f92e）
    SPHomeSection *todaySection = [[SPHomeSection alloc] init];
    todaySection.sectionId = @"today";
    todaySection.title = @"今日推荐";
    todaySection.style = SPHomeSectionStyleSquareCards;
    todaySection.items = @[
        [self itemWithId:@"td_1" title:@"烟火里的尘埃" subtitle:@"李雨婷" tagText:nil primary:0x182A5E secondary:0x0B1024 symbol:@"sparkles" badge:@"烟火"],
        [self itemWithId:@"td_2" title:@"偏爱到偏差 乌鸦无童话" subtitle:@"潘成（皮卡潘）" tagText:nil primary:0x0F4D5A secondary:0x071E26 symbol:@"drop.fill" badge:@"偏爱"],
        [self itemWithId:@"td_3" title:@"可惜沒如果" subtitle:@"林俊傑" tagText:nil primary:0x086E51 secondary:0x0C2B21 symbol:@"music.quarternote.3" badge:@"GENESIS"],
        [self itemWithId:@"td_4" title:@"天后" subtitle:@"陈势安" tagText:nil primary:0x5C3D34 secondary:0x261814 symbol:@"person.fill" badge:@"天后"],
    ];

    // 3. 推荐电台（对照截图 f92e）
    SPHomeSection *radioSection = [[SPHomeSection alloc] init];
    radioSection.sectionId = @"radio";
    radioSection.title = @"推荐电台";
    radioSection.style = SPHomeSectionStyleRadioCards;
    radioSection.items = @[
        [self itemWithId:@"rd_1" title:@"薛之謙" subtitle:@"Eric Chou, Joker Xue, A-Lin, Mayday, Ren Ran" tagText:@"电台" primary:0xFFA37B secondary:0xE07A52 symbol:@"dot.radiowaves.left.and.right" badge:@"薛"],
        [self itemWithId:@"rd_2" title:@"鄧紫棋" subtitle:@"陳奕迅，林俊傑，鄧紫棋，周興哲，孙燕姿" tagText:@"电台" primary:0xFF9EBA secondary:0xD96C8C symbol:@"dot.radiowaves.left.and.right" badge:@"G.E.M."],
        [self itemWithId:@"rd_3" title:@"陳奕迅" subtitle:@"謝安琪、林俊傑、孙燕姿、梁靜茹" tagText:@"电台" primary:0x95D5B2 secondary:0x52B788 symbol:@"dot.radiowaves.left.and.right" badge:@"Eason"],
        [self itemWithId:@"rd_4" title:@"周杰倫" subtitle:@"陶喆、王力宏、林俊傑、方大同" tagText:@"电台" primary:0xA3C4F3 secondary:0x5E8CE0 symbol:@"dot.radiowaves.left.and.right" badge:@"Jay"],
    ];

    // 4. 收录你喜爱歌曲的专辑（对照截图 043d）
    SPHomeSection *albumSection = [[SPHomeSection alloc] init];
    albumSection.sectionId = @"albums";
    albumSection.title = @"收录你喜爱歌曲的专辑";
    albumSection.style = SPHomeSectionStyleAlbumCards;
    albumSection.items = @[
        [self itemWithId:@"al_1" title:@"雪子十二支" subtitle:@"沈学风.硕果" tagText:@"专辑" primary:0xB80F18 secondary:0x520509 symbol:@"opticaldisc.fill" badge:@"十二支"],
        [self itemWithId:@"al_2" title:@"同源" subtitle:@"等一下就回家" tagText:@"EP" primary:0x4EA8DE secondary:0x2D6A4F symbol:@"water.waves" badge:@"同源"],
        [self itemWithId:@"al_3" title:@"新地球" subtitle:@"林俊傑" tagText:@"专辑" primary:0x086E51 secondary:0x062D21 symbol:@"globe.asia.australia.fill" badge:@"新地球"],
        [self itemWithId:@"al_4" title:@"摩天动物园" subtitle:@"鄧紫棋" tagText:@"专辑" primary:0xC8553D secondary:0x582F0E symbol:@"flame.fill" badge:@"摩天"],
    ];

    // 5. 你最爱的艺人（对照截图 043d 圆形头像）
    SPHomeSection *artistSection = [[SPHomeSection alloc] init];
    artistSection.sectionId = @"artists";
    artistSection.title = @"你最爱的艺人";
    artistSection.style = SPHomeSectionStyleArtistCircle;
    artistSection.items = @[
        [self itemWithId:@"ar_1" title:@"鄧紫棋" subtitle:@"艺人" tagText:nil primary:0xD4623B secondary:0x6B2717 symbol:@"music.mic" badge:@"鄧"],
        [self itemWithId:@"ar_2" title:@"薛之謙" subtitle:@"艺人" tagText:nil primary:0x3A3A3C secondary:0x141416 symbol:@"music.mic" badge:@"薛"],
        [self itemWithId:@"ar_3" title:@"陳奕迅" subtitle:@"艺人" tagText:nil primary:0x4F5D75 secondary:0x1E2530 symbol:@"music.mic" badge:@"陳"],
        [self itemWithId:@"ar_4" title:@"林俊傑" subtitle:@"艺人" tagText:nil primary:0x1B6B53 secondary:0x0B2E24 symbol:@"music.mic" badge:@"JJ"],
        [self itemWithId:@"ar_5" title:@"周杰倫" subtitle:@"艺人" tagText:nil primary:0x7B5E3B secondary:0x2B2014 symbol:@"music.mic" badge:@"周"],
    ];

    // 6. 最近播放（对照截图 f92e 底部，带「显示全部」）
    SPHomeSection *recentSection = [[SPHomeSection alloc] init];
    recentSection.sectionId = @"recent";
    recentSection.title = @"最近播放";
    recentSection.actionText = @"显示全部";
    recentSection.style = SPHomeSectionStyleRecentSmall;
    recentSection.items = @[
        [self itemWithId:@"rc_1" title:@"破晓" subtitle:@"专辑・姚晓棠" tagText:nil primary:0x483C6C secondary:0x1D1633 symbol:@"sun.horizon.fill" badge:@"破晓"],
        [self itemWithId:@"rc_2" title:@"薛之谦全曲合集" subtitle:@"歌单・薛洛." tagText:nil primary:0x7D1B4D secondary:0x240918 symbol:@"music.note.list" badge:@"合集"],
        [self itemWithId:@"rc_3" title:@"說散就散" subtitle:@"单曲・袁婭維" tagText:nil primary:0x5B2E66 secondary:0x1F0E24 symbol:@"music.note" badge:@"散"],
        [self itemWithId:@"rc_4" title:@"突然好想你" subtitle:@"单曲・五月天" tagText:nil primary:0x2D4B73 secondary:0x101E33 symbol:@"star.fill" badge:@"五月天"],
    ];

    NSMutableArray<SPHomeSection *> *result = [NSMutableArray array];

    // 关键规则：仅当用户已经关注/收藏了内容时，才在首页最顶部显示 2 列快捷小卡片；否则不显示
    if (self.mutableFollowedItems.count > 0) {
        SPHomeSection *shortcutSection = [[SPHomeSection alloc] init];
        shortcutSection.sectionId = @"shortcuts";
        shortcutSection.style = SPHomeSectionStyleShortcutGrid;
        shortcutSection.items = [self.mutableFollowedItems copy];
        [result addObject:shortcutSection];
    }

    if (filterIndex == 1) {
        // 「音乐」筛选
        [result addObjectsFromArray:@[guessSection, todaySection, albumSection, radioSection, recentSection]];
    } else {
        // 「全部」
        [result addObjectsFromArray:@[guessSection, todaySection, radioSection, albumSection, artistSection, recentSection]];
    }
    return [result copy];
}

@end
