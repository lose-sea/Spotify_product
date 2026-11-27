//
//  SPHomeViewController.m
//  Spotify_MusicPlayer
//
//  严格对照原版 Spotify 真机截图（f92e / 043d / 5293）构建的完整首页：
//  全部模块 100% 由真实在线音乐图片（SDWebImage 加载）驱动：
//  1. 顶部 2 列快捷访问卡片（精选歌单真实封面）
//  2. 今日推荐（推荐新歌真实封面）
//  3. 推荐电台（三连真实圆形艺人头像 + 粉橙/粉红/浅绿电台卡）
//  4. 精选歌单（/personalized 真实摄影封面）
//  5. 收录你喜爱歌曲的专辑（/album/newest 真实专辑封面 + 类型标签）
//  6. 你最爱的艺人（/top/artists 真实圆形艺人肖像）
//

#import "SPHomeViewController.h"
#import "SPHomeCells.h"
#import "SPMockDataManager.h"
#import "SPMusicService.h"
#import "SPSearchService.h"
#import "SPMusicPlayerManager.h"
#import "SPUserService.h"
#import "SPMediaDetailViewController.h"
#import "SPConstants.h"
#import "SPToastView.h"
#import <Masonry/Masonry.h>

static NSString * const kShortcutCellID = @"SPHomeShortcutCell";
static NSString * const kMediaCellID    = @"SPHomeMediaCardCell";
static NSString * const kRadioCellID    = @"SPHomeRadioCardCell";
static NSString * const kArtistCellID   = @"SPHomeArtistCircleCell";
static NSString * const kReleaseCellID  = @"SPHomeReleaseCardCell";
static NSString * const kHeaderKind     = @"SPHomeSectionHeaderView";

@interface SPHomeViewController () <UICollectionViewDataSource, UICollectionViewDelegate>

@property (nonatomic, copy) NSString *username;
@property (nonatomic, strong) UIView *topHeaderView;
@property (nonatomic, strong) UIButton *avatarButton;
@property (nonatomic, strong) UIScrollView *chipScrollView;
@property (nonatomic, strong) UIStackView *chipStackView;

@property (nonatomic, strong) UIButton *allChipButton;
@property (nonatomic, strong) UIView *musicGroupContainer;
@property (nonatomic, strong) UIButton *musicChipButton;
@property (nonatomic, strong) UIButton *followingChipButton;
@property (nonatomic, strong) UIButton *podcastChipButton;
@property (nonatomic, strong) UIButton *audiobookChipButton;

@property (nonatomic, assign) NSInteger selectedFilterIndex;

@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) UIRefreshControl *refreshControl;
@property (nonatomic, copy) NSArray<SPHomeSection *> *sections;

// 全量真实在线数据
@property (nonatomic, copy) NSArray<SPPlaylistModel *> *livePlaylists;
@property (nonatomic, copy) NSArray<SPSongModel *> *liveNewSongs;
@property (nonatomic, copy) NSArray<SPArtistModel *> *liveTopArtists;
@property (nonatomic, copy) NSArray<SPAlbumModel *> *liveNewestAlbums;

@end

@implementation SPHomeViewController

- (instancetype)initWithUsername:(NSString *)username {
    self = [super init];
    if (self) {
        _username = [username copy] ?: @"lose_sea";
        _selectedFilterIndex = 0;
        _livePlaylists = @[];
        _liveNewSongs = @[];
        _liveTopArtists = @[];
        _liveNewestAlbums = @[];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    [self setupTopHeader];
    [self setupCollectionView];
    [self loadLiveHomeData];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:animated];
    [self refreshAvatarInitial];
}

- (void)refreshAvatarInitial {
    SPUserModel *u = [SPUserService sharedService].currentUser;
    NSString *name = u.nickname.length > 0 ? u.nickname : (u.username.length > 0 ? u.username : self.username);
    NSString *initial = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"L";
    [self.avatarButton setTitle:initial forState:UIControlStateNormal];
}

#pragma mark - 并行拉取全部真实在线音乐数据与封面

- (void)loadLiveHomeData {
    dispatch_group_t group = dispatch_group_create();
    __weak typeof(self) weakSelf = self;

    dispatch_group_enter(group);
    [[SPMusicService sharedService] fetchPersonalizedPlaylistsWithLimit:14 completion:^(NSArray<SPPlaylistModel *> *playlists, SPDataSourceType source, NSError * _Nullable error) {
        if (playlists.count > 0) weakSelf.livePlaylists = playlists;
        dispatch_group_leave(group);
    }];

    dispatch_group_enter(group);
    [[SPMusicService sharedService] fetchRecommendedNewSongsWithLimit:12 completion:^(NSArray<SPSongModel *> *songs, SPDataSourceType source, NSError * _Nullable error) {
        if (songs.count > 0) {
            weakSelf.liveNewSongs = songs;
            [[SPMusicPlayerManager sharedManager] preloadInitialSongIfIdle:songs.firstObject];
        }
        dispatch_group_leave(group);
    }];

    dispatch_group_enter(group);
    [[SPMusicService sharedService] fetchTopArtistsWithLimit:12 completion:^(NSArray<SPArtistModel *> *artists, SPDataSourceType source, NSError * _Nullable error) {
        if (artists.count > 0) weakSelf.liveTopArtists = artists;
        dispatch_group_leave(group);
    }];

    dispatch_group_enter(group);
    [[SPMusicService sharedService] fetchNewestAlbumsWithLimit:10 completion:^(NSArray<SPAlbumModel *> *albums, SPDataSourceType source, NSError * _Nullable error) {
        if (albums.count > 0) weakSelf.liveNewestAlbums = albums;
        dispatch_group_leave(group);
    }];

    dispatch_group_notify(group, dispatch_get_main_queue(), ^{
        [weakSelf.refreshControl endRefreshing];
        [weakSelf rebuildSections];
    });
}

- (void)rebuildSections {
    NSMutableArray<SPHomeSection *> *result = [NSMutableArray array];

    // 「关注中」Tab：用真实新歌构建单列最新发布大卡片（全部带真实封面）
    if (self.selectedFilterIndex == 2) {
        if (self.liveNewSongs.count > 0) {
            SPHomeSection *relSec = [[SPHomeSection alloc] init];
            relSec.sectionId = @"following_releases";
            relSec.title = @"关注艺人的最新发布";
            relSec.style = SPHomeSectionStyleReleaseCards;
            NSArray<UIColor *> *cardPalette = @[
                [UIColor colorWithRed:42.0/255.0 green:56.0/255.0 blue:74.0/255.0 alpha:1.0],
                [UIColor colorWithRed:68.0/255.0 green:42.0/255.0 blue:52.0/255.0 alpha:1.0],
                [UIColor colorWithRed:34.0/255.0 green:70.0/255.0 blue:58.0/255.0 alpha:1.0],
                [UIColor colorWithRed:74.0/255.0 green:54.0/255.0 blue:36.0/255.0 alpha:1.0]
            ];
            NSMutableArray<SPHomeItem *> *items = [NSMutableArray array];
            NSInteger cnt = MIN((NSInteger)self.liveNewSongs.count, 8);
            for (NSInteger i = 0; i < cnt; i++) {
                SPSongModel *s = self.liveNewSongs[i];
                SPHomeItem *item = [[SPHomeItem alloc] init];
                item.itemId = s.songId;
                item.title = s.artistName;
                item.subtitle = [NSString stringWithFormat:@"单曲・%@", s.albumName.length > 0 ? s.albumName : @"最新发行"];
                item.tagText = [NSString stringWithFormat:@"1首歌曲・%@", s.title];
                item.coverURL = s.coverURL;
                item.primaryColor = cardPalette[i % cardPalette.count];
                item.secondaryColor = [UIColor colorWithWhite:0.12 alpha:1.0];
                item.songModel = s;
                [items addObject:item];
            }
            relSec.items = [items copy];
            [result addObject:relSec];
        }
        self.sections = [result copy];
        [self.collectionView reloadData];
        return;
    }

    // 1. 顶部 2 列快速访问网格（严格对齐截图 f92e / 5293，取前 6 张真实精选歌单封面）
    if (self.livePlaylists.count >= 2) {
        SPHomeSection *shortcutSec = [[SPHomeSection alloc] init];
        shortcutSec.sectionId = @"shortcut_grid";
        shortcutSec.style = SPHomeSectionStyleShortcutGrid;
        NSMutableArray<SPHomeItem *> *items = [NSMutableArray array];
        NSInteger cnt = MIN((NSInteger)self.livePlaylists.count, 6);
        for (NSInteger i = 0; i < cnt; i++) {
            SPPlaylistModel *pl = self.livePlaylists[i];
            SPHomeItem *item = [[SPHomeItem alloc] init];
            item.itemId = pl.playlistId;
            item.title = pl.name;
            item.coverURL = pl.coverURL;
            item.primaryColor = [UIColor colorWithWhite:0.18 alpha:1.0];
            item.secondaryColor = [UIColor colorWithWhite:0.12 alpha:1.0];
            item.playlistModel = pl;
            [items addObject:item];
        }
        shortcutSec.items = [items copy];
        [result addObject:shortcutSec];
    }

    // 2. 今日推荐（严格对齐截图 f92e：真实新歌封面）
    if (self.liveNewSongs.count > 0) {
        SPHomeSection *todaySec = [[SPHomeSection alloc] init];
        todaySec.sectionId = @"today_picks";
        todaySec.title = @"今日推荐";
        todaySec.style = SPHomeSectionStyleSquareCards;
        NSMutableArray<SPHomeItem *> *items = [NSMutableArray array];
        for (SPSongModel *song in self.liveNewSongs) {
            SPHomeItem *item = [[SPHomeItem alloc] init];
            item.itemId = song.songId;
            item.title = song.title;
            item.subtitle = song.artistName;
            item.coverURL = song.coverURL;
            item.primaryColor = [UIColor colorWithWhite:0.16 alpha:1.0];
            item.secondaryColor = [UIColor colorWithWhite:0.10 alpha:1.0];
            item.songModel = song;
            [items addObject:item];
        }
        todaySec.items = [items copy];
        [result addObject:todaySec];
    }

    // 3. 推荐电台（严格对齐截图 f92e：粉橙/粉红/薄荷绿电台卡 + 3 个真实圆形艺人头像）
    if (self.liveTopArtists.count >= 3) {
        SPHomeSection *radioSec = [[SPHomeSection alloc] init];
        radioSec.sectionId = @"radio_picks";
        radioSec.title = @"推荐电台";
        radioSec.style = SPHomeSectionStyleRadioCards;
        NSArray<UIColor *> *radioColors = @[
            [UIColor colorWithRed:255.0/255.0 green:162.0/255.0 blue:118.0/255.0 alpha:1.0], // 暖橘
            [UIColor colorWithRed:255.0/255.0 green:158.0/255.0 blue:188.0/255.0 alpha:1.0], // 粉红
            [UIColor colorWithRed:148.0/255.0 green:226.0/255.0 blue:174.0/255.0 alpha:1.0], // 薄荷绿
            [UIColor colorWithRed:250.0/255.0 green:206.0/255.0 blue:114.0/255.0 alpha:1.0], // 暖黄
            [UIColor colorWithRed:178.0/255.0 green:168.0/255.0 blue:246.0/255.0 alpha:1.0], // 浅紫
            [UIColor colorWithRed:134.0/255.0 green:212.0/255.0 blue:238.0/255.0 alpha:1.0], // 天蓝
        ];
        NSMutableArray<SPHomeItem *> *items = [NSMutableArray array];
        NSInteger cnt = MIN((NSInteger)self.liveTopArtists.count, 6);
        for (NSInteger i = 0; i < cnt; i++) {
            SPArtistModel *center = self.liveTopArtists[i];
            SPArtistModel *left = self.liveTopArtists[(i + 1) % self.liveTopArtists.count];
            SPArtistModel *right = self.liveTopArtists[(i + 2) % self.liveTopArtists.count];
            SPHomeItem *item = [[SPHomeItem alloc] init];
            item.itemId = [NSString stringWithFormat:@"radio_%@", center.artistId];
            item.title = center.name;
            item.subtitle = [NSString stringWithFormat:@"%@、%@、%@ 等相似艺人", center.name, left.name, right.name];
            item.coverURL = center.avatarURL;
            item.extraCoverURLs = @[left.avatarURL ?: @"", right.avatarURL ?: @""];
            item.primaryColor = radioColors[i % radioColors.count];
            item.artistModel = center;
            [items addObject:item];
        }
        radioSec.items = [items copy];
        [result addObject:radioSec];
    }

    // 4. 收录你喜爱歌曲的专辑（严格对齐截图 043d：真实专辑封面 + 「专辑」标签）
    if (self.liveNewestAlbums.count > 0) {
        SPHomeSection *albumSec = [[SPHomeSection alloc] init];
        albumSec.sectionId = @"favorite_albums";
        albumSec.title = @"收录你喜爱歌曲的专辑";
        albumSec.style = SPHomeSectionStyleAlbumCards;
        NSMutableArray<SPHomeItem *> *items = [NSMutableArray array];
        for (SPAlbumModel *al in self.liveNewestAlbums) {
            SPHomeItem *item = [[SPHomeItem alloc] init];
            item.itemId = al.albumId;
            item.title = al.name;
            item.subtitle = al.artistName;
            item.tagText = (al.trackCount > 0 && al.trackCount <= 5) ? @"EP" : @"专辑";
            item.coverURL = al.coverURL;
            item.primaryColor = [UIColor colorWithWhite:0.16 alpha:1.0];
            item.secondaryColor = [UIColor colorWithWhite:0.10 alpha:1.0];
            item.albumModel = al;
            [items addObject:item];
        }
        albumSec.items = [items copy];
        [result addObject:albumSec];
    }

    // 5. 你最爱的艺人（严格对齐截图 043d：正圆形真实艺人肖像）
    if (self.liveTopArtists.count > 0) {
        SPHomeSection *artistSec = [[SPHomeSection alloc] init];
        artistSec.sectionId = @"favorite_artists";
        artistSec.title = @"你最爱的艺人";
        artistSec.style = SPHomeSectionStyleArtistCircle;
        NSMutableArray<SPHomeItem *> *items = [NSMutableArray array];
        for (SPArtistModel *ar in self.liveTopArtists) {
            SPHomeItem *item = [[SPHomeItem alloc] init];
            item.itemId = ar.artistId;
            item.title = ar.name;
            item.coverURL = ar.avatarURL;
            item.primaryColor = [UIColor colorWithWhite:0.16 alpha:1.0];
            item.secondaryColor = [UIColor colorWithWhite:0.10 alpha:1.0];
            item.artistModel = ar;
            [items addObject:item];
        }
        artistSec.items = [items copy];
        [result addObject:artistSec];
    }

    // 6. 精选歌单（余下的 /personalized 真实摄影封面歌单）
    if (self.livePlaylists.count > 6) {
        SPHomeSection *plSec = [[SPHomeSection alloc] init];
        plSec.sectionId = @"curated_playlists";
        plSec.title = @"为你精选歌单";
        plSec.style = SPHomeSectionStyleSquareCards;
        NSMutableArray<SPHomeItem *> *items = [NSMutableArray array];
        for (NSInteger i = 6; i < (NSInteger)self.livePlaylists.count; i++) {
            SPPlaylistModel *pl = self.livePlaylists[i];
            SPHomeItem *item = [[SPHomeItem alloc] init];
            item.itemId = pl.playlistId;
            item.title = pl.name;
            item.subtitle = [NSString stringWithFormat:@"歌单・%ld 首歌曲", (long)pl.songCount];
            item.coverURL = pl.coverURL;
            item.primaryColor = [UIColor colorWithWhite:0.16 alpha:1.0];
            item.secondaryColor = [UIColor colorWithWhite:0.10 alpha:1.0];
            item.playlistModel = pl;
            [items addObject:item];
        }
        plSec.items = [items copy];
        [result addObject:plSec];
    }

    self.sections = [result copy];
    [self.collectionView reloadData];
}

#pragma mark - 顶部自定义 Header

- (void)setupTopHeader {
    self.topHeaderView = [[UIView alloc] init];
    self.topHeaderView.backgroundColor = [UIColor systemBackgroundColor];
    [self.view addSubview:self.topHeaderView];

    UIButton *avatarBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.avatarButton = avatarBtn;
    avatarBtn.backgroundColor = [UIColor colorWithRed:200.0 / 255.0 green:122.0 / 255.0 blue:77.0 / 255.0 alpha:1.0];
    [avatarBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    avatarBtn.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightBold];
    avatarBtn.layer.cornerRadius = 17.0;
    [avatarBtn addTarget:self action:@selector(handleAvatarTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.topHeaderView addSubview:avatarBtn];
    [self refreshAvatarInitial];

    self.chipScrollView = [[UIScrollView alloc] init];
    self.chipScrollView.showsHorizontalScrollIndicator = NO;
    self.chipScrollView.alwaysBounceHorizontal = YES;
    [self.topHeaderView addSubview:self.chipScrollView];

    self.chipStackView = [[UIStackView alloc] init];
    self.chipStackView.axis = UILayoutConstraintAxisHorizontal;
    self.chipStackView.spacing = 8.0;
    self.chipStackView.alignment = UIStackViewAlignmentCenter;
    [self.chipScrollView addSubview:self.chipStackView];

    self.allChipButton       = [self buildChipButtonWithTitle:@"全部" tag:0];
    self.musicChipButton     = [self buildChipButtonWithTitle:@"音乐" tag:1];
    self.followingChipButton = [self buildChipButtonWithTitle:@"关注中" tag:2];
    self.podcastChipButton   = [self buildChipButtonWithTitle:@"播客" tag:3];
    self.audiobookChipButton = [self buildChipButtonWithTitle:@"有声书" tag:4];

    self.musicGroupContainer = [[UIView alloc] init];
    self.musicGroupContainer.backgroundColor = [UIColor secondarySystemBackgroundColor];
    self.musicGroupContainer.layer.cornerRadius = 16.0;
    self.musicGroupContainer.clipsToBounds = YES;

    UIStackView *musicInnerStack = [[UIStackView alloc] initWithArrangedSubviews:@[self.musicChipButton, self.followingChipButton]];
    musicInnerStack.axis = UILayoutConstraintAxisHorizontal;
    musicInnerStack.spacing = 0.0;
    musicInnerStack.alignment = UIStackViewAlignmentCenter;
    [self.musicGroupContainer addSubview:musicInnerStack];
    [musicInnerStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.musicGroupContainer);
    }];

    [self.chipStackView addArrangedSubview:self.allChipButton];
    [self.chipStackView addArrangedSubview:self.musicGroupContainer];
    [self.chipStackView addArrangedSubview:self.podcastChipButton];
    [self.chipStackView addArrangedSubview:self.audiobookChipButton];

    [self updateChipStylesAnimated:NO];

    [self.topHeaderView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop);
        make.left.right.equalTo(self.view);
        make.height.mas_equalTo(52.0);
    }];

    [avatarBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.topHeaderView).offset(SPPageHorizontalMargin);
        make.centerY.equalTo(self.topHeaderView);
        make.width.height.mas_equalTo(34.0);
    }];

    [self.chipScrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatarBtn.mas_right).offset(10.0);
        make.right.top.bottom.equalTo(self.topHeaderView);
    }];

    [self.chipStackView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.chipScrollView);
        make.right.equalTo(self.chipScrollView).offset(-SPPageHorizontalMargin);
        make.top.bottom.equalTo(self.chipScrollView);
        make.height.equalTo(self.chipScrollView);
    }];
}

- (UIButton *)buildChipButtonWithTitle:(NSString *)title tag:(NSInteger)tag {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.tag = tag;
    [btn setTitle:title forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightMedium];
    btn.layer.cornerRadius = 16.0;
    btn.contentEdgeInsets = UIEdgeInsetsMake(0, 16.0, 0, 16.0);
    [btn addTarget:self action:@selector(handleChipTapped:) forControlEvents:UIControlEventTouchUpInside];
    [btn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(32.0);
    }];
    return btn;
}

- (void)updateChipStylesAnimated:(BOOL)animated {
    BOOL isAll       = (self.selectedFilterIndex == 0);
    BOOL isMusic     = (self.selectedFilterIndex == 1);
    BOOL isFollowing = (self.selectedFilterIndex == 2);
    BOOL showFollowing = (isMusic || isFollowing);

    void (^applyChanges)(void) = ^{
        self.allChipButton.backgroundColor = isAll ? SPBrandGreenColor() : [UIColor secondarySystemBackgroundColor];
        [self.allChipButton setTitleColor:(isAll ? [UIColor blackColor] : [UIColor labelColor]) forState:UIControlStateNormal];

        self.followingChipButton.hidden = !showFollowing;
        self.followingChipButton.alpha = showFollowing ? 1.0 : 0.0;

        UIColor *activeSubGreen = [UIColor colorWithRed:22.0 / 255.0 green:156.0 / 255.0 blue:68.0 / 255.0 alpha:1.0];
        self.musicGroupContainer.backgroundColor = isFollowing ? activeSubGreen : [UIColor secondarySystemBackgroundColor];
        self.musicChipButton.backgroundColor = showFollowing ? SPBrandGreenColor() : [UIColor clearColor];
        [self.musicChipButton setTitleColor:(showFollowing ? [UIColor blackColor] : [UIColor labelColor]) forState:UIControlStateNormal];
        self.followingChipButton.backgroundColor = [UIColor clearColor];
        [self.followingChipButton setTitleColor:(isFollowing ? [UIColor blackColor] : [UIColor labelColor]) forState:UIControlStateNormal];

        self.podcastChipButton.backgroundColor = [UIColor secondarySystemBackgroundColor];
        [self.podcastChipButton setTitleColor:[UIColor labelColor] forState:UIControlStateNormal];
        self.audiobookChipButton.backgroundColor = [UIColor secondarySystemBackgroundColor];
        [self.audiobookChipButton setTitleColor:[UIColor labelColor] forState:UIControlStateNormal];

        [self.topHeaderView layoutIfNeeded];
    };

    if (animated) {
        [UIView animateWithDuration:0.24 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:0.4 options:UIViewAnimationOptionCurveEaseInOut animations:applyChanges completion:nil];
    } else {
        applyChanges();
    }
}

#pragma mark - UICollectionView + CompositionalLayout

- (void)setupCollectionView {
    UICollectionViewCompositionalLayout *layout = [self buildCompositionalLayout];
    self.collectionView = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    self.collectionView.backgroundColor = [UIColor systemBackgroundColor];
    self.collectionView.showsVerticalScrollIndicator = NO;
    self.collectionView.dataSource = self;
    self.collectionView.delegate = self;
    self.collectionView.contentInset = UIEdgeInsetsMake(6.0, 0, 145.0, 0);

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = SPBrandGreenColor();
    [self.refreshControl addTarget:self action:@selector(loadLiveHomeData) forControlEvents:UIControlEventValueChanged];
    self.collectionView.refreshControl = self.refreshControl;

    [self.collectionView registerClass:[SPHomeShortcutCell class] forCellWithReuseIdentifier:kShortcutCellID];
    [self.collectionView registerClass:[SPHomeMediaCardCell class] forCellWithReuseIdentifier:kMediaCellID];
    [self.collectionView registerClass:[SPHomeRadioCardCell class] forCellWithReuseIdentifier:kRadioCellID];
    [self.collectionView registerClass:[SPHomeArtistCircleCell class] forCellWithReuseIdentifier:kArtistCellID];
    [self.collectionView registerClass:[SPHomeReleaseCardCell class] forCellWithReuseIdentifier:kReleaseCellID];
    [self.collectionView registerClass:[SPHomeSectionHeaderView class]
            forSupplementaryViewOfKind:UICollectionElementKindSectionHeader
                   withReuseIdentifier:kHeaderKind];

    [self.view addSubview:self.collectionView];
    [self.collectionView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.topHeaderView.mas_bottom);
        make.left.right.bottom.equalTo(self.view);
    }];
}

- (UICollectionViewCompositionalLayout *)buildCompositionalLayout {
    __weak typeof(self) weakSelf = self;
    return [[UICollectionViewCompositionalLayout alloc] initWithSectionProvider:^NSCollectionLayoutSection * _Nullable(NSInteger sectionIndex, id<NSCollectionLayoutEnvironment> layoutEnvironment) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || sectionIndex >= strongSelf.sections.count) return nil;
        SPHomeSection *sec = strongSelf.sections[sectionIndex];
        switch (sec.style) {
            case SPHomeSectionStyleShortcutGrid: return [strongSelf shortcutGridSectionLayout];
            case SPHomeSectionStyleSquareCards:  return [strongSelf horizontalCardSectionWithWidth:152.0 height:206.0];
            case SPHomeSectionStyleRadioCards:   return [strongSelf horizontalCardSectionWithWidth:152.0 height:206.0];
            case SPHomeSectionStyleAlbumCards:   return [strongSelf horizontalCardSectionWithWidth:152.0 height:222.0];
            case SPHomeSectionStyleArtistCircle: return [strongSelf horizontalCardSectionWithWidth:146.0 height:186.0];
            case SPHomeSectionStyleRecentSmall:  return [strongSelf horizontalCardSectionWithWidth:114.0 height:164.0];
            case SPHomeSectionStyleReleaseCards: return [strongSelf releaseCardListSectionLayout];
        }
    }];
}

- (NSCollectionLayoutSection *)releaseCardListSectionLayout {
    NSCollectionLayoutSize *itemSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0]
                                                                      heightDimension:[NSCollectionLayoutDimension absoluteDimension:196.0]];
    NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:itemSize];
    NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup verticalGroupWithLayoutSize:itemSize subitems:@[item]];
    NSCollectionLayoutSection *section = [NSCollectionLayoutSection sectionWithGroup:group];
    section.interGroupSpacing = 14.0;
    section.contentInsets = NSDirectionalEdgeInsetsMake(6.0, SPPageHorizontalMargin, 24.0, SPPageHorizontalMargin);
    NSCollectionLayoutSize *headerSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0]
                                                                        heightDimension:[NSCollectionLayoutDimension absoluteDimension:42.0]];
    section.boundarySupplementaryItems = @[[NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:headerSize elementKind:UICollectionElementKindSectionHeader alignment:NSRectAlignmentTop]];
    return section;
}

- (NSCollectionLayoutSection *)shortcutGridSectionLayout {
    NSCollectionLayoutSize *itemSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:0.5]
                                                                      heightDimension:[NSCollectionLayoutDimension absoluteDimension:56.0]];
    NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:itemSize];
    NSCollectionLayoutSize *groupSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0]
                                                                       heightDimension:[NSCollectionLayoutDimension absoluteDimension:56.0]];
    NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:groupSize subitem:item count:2];
    group.interItemSpacing = [NSCollectionLayoutSpacing fixedSpacing:8.0];
    NSCollectionLayoutSection *section = [NSCollectionLayoutSection sectionWithGroup:group];
    section.interGroupSpacing = 8.0;
    section.contentInsets = NSDirectionalEdgeInsetsMake(6.0, SPPageHorizontalMargin, 16.0, SPPageHorizontalMargin);
    return section;
}

- (NSCollectionLayoutSection *)horizontalCardSectionWithWidth:(CGFloat)width height:(CGFloat)height {
    NSCollectionLayoutSize *itemSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension absoluteDimension:width]
                                                                      heightDimension:[NSCollectionLayoutDimension absoluteDimension:height]];
    NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:itemSize];
    NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:itemSize subitems:@[item]];
    NSCollectionLayoutSection *section = [NSCollectionLayoutSection sectionWithGroup:group];
    section.orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous;
    section.interGroupSpacing = 12.0;
    section.contentInsets = NSDirectionalEdgeInsetsMake(4.0, SPPageHorizontalMargin, 18.0, SPPageHorizontalMargin);
    NSCollectionLayoutSize *headerSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0]
                                                                        heightDimension:[NSCollectionLayoutDimension absoluteDimension:42.0]];
    section.boundarySupplementaryItems = @[[NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:headerSize elementKind:UICollectionElementKindSectionHeader alignment:NSRectAlignmentTop]];
    return section;
}

#pragma mark - UICollectionViewDataSource & Delegate

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    return self.sections.count;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.sections[section].items.count;
}

- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    SPHomeSection *sec = self.sections[indexPath.section];
    SPHomeItem *item = sec.items[indexPath.item];

    switch (sec.style) {
        case SPHomeSectionStyleShortcutGrid: {
            SPHomeShortcutCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kShortcutCellID forIndexPath:indexPath];
            [cell configureWithItem:item];
            return cell;
        }
        case SPHomeSectionStyleRadioCards: {
            SPHomeRadioCardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kRadioCellID forIndexPath:indexPath];
            [cell configureWithItem:item];
            return cell;
        }
        case SPHomeSectionStyleArtistCircle: {
            SPHomeArtistCircleCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kArtistCellID forIndexPath:indexPath];
            [cell configureWithItem:item];
            return cell;
        }
        case SPHomeSectionStyleAlbumCards: {
            SPHomeMediaCardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kMediaCellID forIndexPath:indexPath];
            [cell configureWithItem:item showTag:YES compact:NO];
            return cell;
        }
        case SPHomeSectionStyleRecentSmall: {
            SPHomeMediaCardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kMediaCellID forIndexPath:indexPath];
            [cell configureWithItem:item showTag:NO compact:YES];
            return cell;
        }
        case SPHomeSectionStyleSquareCards: {
            SPHomeMediaCardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kMediaCellID forIndexPath:indexPath];
            [cell configureWithItem:item showTag:NO compact:NO];
            return cell;
        }
        case SPHomeSectionStyleReleaseCards: {
            SPHomeReleaseCardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kReleaseCellID forIndexPath:indexPath];
            BOOL isAdded = [[SPMockDataManager sharedManager] isItemFollowed:item.itemId];
            [cell configureWithItem:item isAdded:isAdded];
            __weak typeof(self) weakSelf = self;
            cell.onTapPlay = ^{ [weakSelf handleItemAction:item]; };
            cell.onTapAdd = ^{
                [[SPMockDataManager sharedManager] addFollowedShortcutItem:item];
                [weakSelf.collectionView reloadItemsAtIndexPaths:@[indexPath]];
                [SPToastView showMessage:@"已加入关注"];
            };
            return cell;
        }
    }
}

- (UICollectionReusableView *)collectionView:(UICollectionView *)collectionView
           viewForSupplementaryElementOfKind:(NSString *)kind
                                 atIndexPath:(NSIndexPath *)indexPath {
    SPHomeSectionHeaderView *header = [collectionView dequeueReusableSupplementaryViewOfKind:kind withReuseIdentifier:kHeaderKind forIndexPath:indexPath];
    SPHomeSection *sec = self.sections[indexPath.section];
    [header configureWithTitle:(sec.title ?: @"") actionText:sec.actionText];
    return header;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    SPHomeItem *item = self.sections[indexPath.section].items[indexPath.item];
    [self handleItemAction:item];
}

- (void)handleItemAction:(SPHomeItem *)item {
    if (item.songModel) {
        [[SPMusicPlayerManager sharedManager] playSong:item.songModel inQueue:self.liveNewSongs];
        return;
    }
    if (item.playlistModel) {
        [self.navigationController pushViewController:[SPMediaDetailViewController detailWithOnlinePlaylist:item.playlistModel] animated:YES];
        return;
    }
    if (item.albumModel) {
        [self.navigationController pushViewController:[SPMediaDetailViewController detailWithAlbum:item.albumModel] animated:YES];
        return;
    }
    if (item.artistModel) {
        [self.navigationController pushViewController:[SPMediaDetailViewController detailWithArtist:item.artistModel] animated:YES];
        return;
    }
}

#pragma mark - 交互事件

- (void)handleAvatarTapped {
    if (self.onTapAvatar) self.onTapAvatar();
}

- (void)handleChipTapped:(UIButton *)sender {
    if (sender.tag == 3 || sender.tag == 4) {
        NSString *name = sender.tag == 3 ? @"播客" : @"有声书";
        [SPToastView showMessage:[NSString stringWithFormat:@"当前版本暂不支持「%@」频道", name]];
        return;
    }
    NSInteger targetIndex = sender.tag;
    if (self.selectedFilterIndex == targetIndex) {
        if (targetIndex == 2) targetIndex = 1;
        else if (targetIndex == 1) targetIndex = 0;
        else return;
    }
    self.selectedFilterIndex = targetIndex;
    [self updateChipStylesAnimated:YES];
    [self rebuildSections];
    [self.collectionView setContentOffset:CGPointMake(0, -self.collectionView.contentInset.top) animated:YES];
}

@end
