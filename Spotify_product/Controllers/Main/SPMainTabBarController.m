//
//  SPMainTabBarController.m
//  Spotify_MusicPlayer
//
//  Spotify 完整成品主容器：
//  5-Tab 原版贴底栏（主页 / 搜索 / 音乐库 / Premium / 创建）
//  + 全局悬浮 SPMiniPlayerView（实时绑定 SPMusicPlayerManager）
//  + 网络源状态提示条 + 侧滑抽屉手势 + 新建歌单（WCDB 持久化）
//

#import "SPMainTabBarController.h"
#import "SPHomeViewController.h"
#import "SPSearchViewController.h"
#import "SPLibraryViewController.h"
#import "SPPremiumViewController.h"
#import "SPDrawerMenuViewController.h"
#import "SPProfileViewController.h"
#import "SPDownloadViewController.h"
#import "SPSettingsViewController.h"
#import "SPRecentPlaysViewController.h"
#import "SPNowPlayingViewController.h"
#import "SPMiniPlayerView.h"
#import "SPMusicPlayerManager.h"
#import "SPDatabaseManager.h"
#import "SPUserService.h"
#import "SPNetworkManager.h"
#import "SPConstants.h"
#import "SPThemeManager.h"
#import "SPToastView.h"
#import <Masonry/Masonry.h>

typedef NS_ENUM(NSUInteger, SPMainTabIndex) {
    SPMainTabIndexHome    = 0,
    SPMainTabIndexSearch  = 1,
    SPMainTabIndexLibrary = 2,
    SPMainTabIndexPremium = 3,
    SPMainTabIndexCreate  = 4,
};

#pragma mark - 自定义 Spotify 原版底部 TabBar 按钮项

@interface SPCustomTabItemView : UIControl
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIImage *normalImage;
@property (nonatomic, strong) UIImage *selectedImage;
- (instancetype)initWithTitle:(NSString *)title normalImage:(UIImage *)normalImage selectedImage:(UIImage *)selectedImage;
- (void)setActive:(BOOL)active;
@end

@implementation SPCustomTabItemView
- (instancetype)initWithTitle:(NSString *)title normalImage:(UIImage *)normalImage selectedImage:(UIImage *)selectedImage {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _normalImage = normalImage;
        _selectedImage = selectedImage;
        self.iconView = [[UIImageView alloc] initWithImage:normalImage];
        self.iconView.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:self.iconView];
        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.text = title;
        self.titleLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightMedium];
        self.titleLabel.textAlignment = NSTextAlignmentCenter;
        [self addSubview:self.titleLabel];
        [self.iconView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self).offset(8.0);
            make.centerX.equalTo(self);
            make.width.height.mas_equalTo(23.0);
        }];
        [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.iconView.mas_bottom).offset(3.0);
            make.left.right.equalTo(self);
        }];
        [self setActive:NO];
    }
    return self;
}
- (void)setActive:(BOOL)active {
    self.iconView.image = active ? self.selectedImage : self.normalImage;
    UIColor *tint = active ? [UIColor labelColor] : [UIColor secondaryLabelColor];
    self.iconView.tintColor = tint;
    self.titleLabel.textColor = tint;
}
@end

#pragma mark - SPMainTabBarController

@interface SPMainTabBarController () <UIGestureRecognizerDelegate>

@property (nonatomic, strong, readwrite) SPMiniPlayerView *miniPlayerView;
@property (nonatomic, strong) UIView *customTabBarContainer;
@property (nonatomic, strong) CAGradientLayer *tabBarGradientLayer;
@property (nonatomic, strong) NSArray<SPCustomTabItemView *> *tabItemViews;
@property (nonatomic, strong) UILabel *networkBannerLabel;

@end

@implementation SPMainTabBarController

- (instancetype)initWithUsername:(NSString *)username {
    self = [super init];
    if (self) {
        _username = [username copy] ?: @"lose_sea";
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tabBar.hidden = YES;

    [self setupChildViewControllers];
    [self setupCustomTabBar];
    [self setupMiniPlayer];
    [self setupNetworkBanner];
    [self setupEdgeDrawerGesture];
    [self bindNotifications];
    [self selectTabAtIndex:SPMainTabIndexHome];
    [self syncMiniPlayerFromManager];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.tabBarGradientLayer.frame = self.customTabBarContainer.bounds;
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateTabBarGradientColors];
    }
}

#pragma mark - 手势与通知

- (void)setupEdgeDrawerGesture {
    UIScreenEdgePanGestureRecognizer *edgePan = [[UIScreenEdgePanGestureRecognizer alloc] initWithTarget:self action:@selector(handleEdgePan:)];
    edgePan.edges = UIRectEdgeLeft;
    edgePan.delegate = self;
    [self.view addGestureRecognizer:edgePan];
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if ([self.selectedViewController isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)self.selectedViewController;
        return nav.viewControllers.count == 1;
    }
    return YES;
}

- (void)handleEdgePan:(UIScreenEdgePanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) {
        [self presentDrawerMenu];
    }
}

- (void)bindNotifications {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(syncMiniPlayerFromManager) name:SPPlayerSongDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(syncMiniPlayerState) name:SPPlayerStateDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(syncMiniPlayerProgress) name:SPPlayerProgressDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(syncMiniPlayerFavorite) name:SPFavoritesDidUpdateNotification object:nil];
    [nc addObserver:self selector:@selector(updateNetworkBanner) name:SPNetworkSourceDidChangeNotification object:nil];
}

#pragma mark - 组装子控制器

- (void)setupChildViewControllers {
    __weak typeof(self) weakSelf = self;
    NSString *activeName = [SPUserService sharedService].currentUser.nickname.length > 0
        ? [SPUserService sharedService].currentUser.nickname
        : ([SPUserService sharedService].currentUser.username ?: (self.username ?: @"lose_sea"));

    // Tab 0：首页
    SPHomeViewController *homeVC = [[SPHomeViewController alloc] initWithUsername:activeName];
    homeVC.onTapAvatar = ^{ [weakSelf presentDrawerMenu]; };
    UINavigationController *homeNav = [[UINavigationController alloc] initWithRootViewController:homeVC];

    // Tab 1：搜索
    SPSearchViewController *searchVC = [[SPSearchViewController alloc] initWithUsername:activeName];
    searchVC.onTapAvatar = ^{ [weakSelf presentDrawerMenu]; };
    UINavigationController *searchNav = [[UINavigationController alloc] initWithRootViewController:searchVC];

    // Tab 2：音乐库
    SPLibraryViewController *libraryVC = [[SPLibraryViewController alloc] initWithUsername:activeName];
    libraryVC.onTapAvatar = ^{ [weakSelf presentDrawerMenu]; };
    libraryVC.onTapCreatePlaylist = ^{ [weakSelf presentCreatePlaylistDialog]; };
    libraryVC.onTapDownloads = ^{
        [weakSelf pushViewControllerInCurrentTab:[[SPDownloadViewController alloc] init]];
    };
    UINavigationController *libraryNav = [[UINavigationController alloc] initWithRootViewController:libraryVC];

    // Tab 3：Premium
    SPPremiumViewController *premiumVC = [[SPPremiumViewController alloc] init];
    UINavigationController *premiumNav = [[UINavigationController alloc] initWithRootViewController:premiumVC];

    self.viewControllers = @[homeNav, searchNav, libraryNav, premiumNav];
}

#pragma mark - 5-Tab 贴底栏

- (void)setupCustomTabBar {
    self.customTabBarContainer = [[UIView alloc] init];
    [self.view addSubview:self.customTabBarContainer];

    self.tabBarGradientLayer = [CAGradientLayer layer];
    self.tabBarGradientLayer.startPoint = CGPointMake(0.5, 0.0);
    self.tabBarGradientLayer.endPoint = CGPointMake(0.5, 1.0);
    [self.customTabBarContainer.layer insertSublayer:self.tabBarGradientLayer atIndex:0];
    [self updateTabBarGradientColors];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.distribution = UIStackViewDistributionFillEqually;
    [self.customTabBarContainer addSubview:stack];

    UIImageSymbolConfiguration *symCfg = [UIImageSymbolConfiguration configurationWithPointSize:20.0 weight:UIImageSymbolWeightRegular];
    UIImage *spotifyIcon = [[UIImage imageNamed:@"SpotifyMark"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];

    NSArray<SPCustomTabItemView *> *items = @[
        [[SPCustomTabItemView alloc] initWithTitle:@"主页"
                                       normalImage:[UIImage systemImageNamed:@"house" withConfiguration:symCfg]
                                     selectedImage:[UIImage systemImageNamed:@"house.fill" withConfiguration:symCfg]],
        [[SPCustomTabItemView alloc] initWithTitle:@"搜索"
                                       normalImage:[UIImage systemImageNamed:@"magnifyingglass" withConfiguration:symCfg]
                                     selectedImage:[UIImage systemImageNamed:@"magnifyingglass" withConfiguration:symCfg]],
        [[SPCustomTabItemView alloc] initWithTitle:@"音乐库"
                                       normalImage:[UIImage systemImageNamed:@"books.vertical" withConfiguration:symCfg]
                                     selectedImage:[UIImage systemImageNamed:@"books.vertical.fill" withConfiguration:symCfg]],
        [[SPCustomTabItemView alloc] initWithTitle:@"Premium"
                                       normalImage:spotifyIcon
                                     selectedImage:spotifyIcon],
        [[SPCustomTabItemView alloc] initWithTitle:@"创建"
                                       normalImage:[UIImage systemImageNamed:@"plus" withConfiguration:symCfg]
                                     selectedImage:[UIImage systemImageNamed:@"plus" withConfiguration:symCfg]],
    ];

    for (NSUInteger i = 0; i < items.count; i++) {
        SPCustomTabItemView *itemView = items[i];
        itemView.tag = i;
        [itemView addTarget:self action:@selector(handleCustomTabTapped:) forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:itemView];
    }
    self.tabItemViews = items;

    [self.customTabBarContainer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.bottom.equalTo(self.view);
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideBottom).offset(-54.0);
    }];

    [stack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self.customTabBarContainer);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom);
    }];
}

- (void)updateTabBarGradientColors {
    BOOL isLight = (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight);
    if (isLight) {
        self.tabBarGradientLayer.colors = @[
            (id)[UIColor colorWithWhite:1.0 alpha:0.92].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:1.0].CGColor
        ];
    } else {
        self.tabBarGradientLayer.colors = @[
            (id)[UIColor colorWithWhite:0.0 alpha:0.86].CGColor,
            (id)[UIColor colorWithWhite:0.0 alpha:0.98].CGColor
        ];
    }
}

- (void)handleCustomTabTapped:(SPCustomTabItemView *)sender {
    if (sender.tag == SPMainTabIndexCreate) {
        [self presentCreateActionSheet];
        return;
    }
    [self selectTabAtIndex:sender.tag];
}

- (void)selectTabAtIndex:(NSUInteger)index {
    self.selectedIndex = index;
    for (NSUInteger i = 0; i < self.tabItemViews.count; i++) {
        [self.tabItemViews[i] setActive:(i == index)];
    }
}

#pragma mark - 全局悬浮 MiniPlayer

- (void)setupMiniPlayer {
    self.miniPlayerView = [[SPMiniPlayerView alloc] init];
    [self.view addSubview:self.miniPlayerView];

    [self.miniPlayerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view).offset(8.0);
        make.right.equalTo(self.view).offset(-8.0);
        make.bottom.equalTo(self.customTabBarContainer.mas_top).offset(-6.0);
        make.height.mas_equalTo(SPMiniPlayerHeight);
    }];

    __weak typeof(self) weakSelf = self;
    self.miniPlayerView.onTapExpand = ^{
        SPNowPlayingViewController *vc = [[SPNowPlayingViewController alloc] init];
        vc.modalPresentationStyle = UIModalPresentationFullScreen;
        [weakSelf presentViewController:vc animated:YES completion:nil];
    };
    self.miniPlayerView.onTapPlayPause = ^(BOOL isNowPlaying) {
        [[SPMusicPlayerManager sharedManager] togglePlayPause];
    };
    self.miniPlayerView.onTapAdd = ^{
        SPSongModel *song = [SPMusicPlayerManager sharedManager].currentSong;
        if (!song) return;
        NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
        [[SPDatabaseManager sharedManager] saveSong:song];
        [[SPDatabaseManager sharedManager] isFavoriteTargetType:SPFavoriteTargetTypeSong targetId:song.songId userId:uid completion:^(BOOL isFav) {
            BOOL nextFav = !isFav;
            [[SPDatabaseManager sharedManager] setFavorite:nextFav targetType:SPFavoriteTargetTypeSong targetId:song.songId userId:uid completion:^(BOOL success) {
                [weakSelf.miniPlayerView setFavorite:nextFav];
                [SPToastView showMessage:nextFav ? @"已添加到「我喜欢的歌曲」" : @"已从「我喜欢的歌曲」移除"];
            }];
        }];
    };
}

- (void)setupNetworkBanner {
    self.networkBannerLabel = [[UILabel alloc] init];
    self.networkBannerLabel.backgroundColor = [UIColor colorWithRed:180.0/255.0 green:96.0/255.0 blue:20.0/255.0 alpha:0.95];
    self.networkBannerLabel.textColor = [UIColor whiteColor];
    self.networkBannerLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
    self.networkBannerLabel.textAlignment = NSTextAlignmentCenter;
    self.networkBannerLabel.text = @"本地网易云服务未连接 · 已切换 iTunes 30s 试听兜底";
    self.networkBannerLabel.hidden = YES;
    [self.view addSubview:self.networkBannerLabel];

    [self.networkBannerLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view);
        make.bottom.equalTo(self.miniPlayerView.mas_top).offset(-4.0);
        make.height.mas_equalTo(22.0);
    }];
}

- (void)updateNetworkBanner {
    self.networkBannerLabel.hidden = [SPNetworkManager sharedManager].isLocalServerAvailable;
}

- (void)syncMiniPlayerFromManager {
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    SPSongModel *song = pm.currentSong;
    if (!song) {
        [self.miniPlayerView configureWithTitle:@"点击任意歌曲开始播放"
                                         artist:@"Spotify"
                                     deviceText:@"♫ iPhone 扬声器"
                                       coverURL:nil
                                     coverImage:nil
                                accentBackColor:[UIColor colorWithRed:21.0/255.0 green:82.0/255.0 blue:64.0/255.0 alpha:1.0]
                                     isFavorite:NO];
        [self.miniPlayerView setPlaying:NO];
        [self.miniPlayerView updateProgress:0];
        return;
    }

    NSString *deviceText = [NSString stringWithFormat:@"♫ %@", pm.playbackSourceHint ?: @"iPhone 扬声器"];
    [self.miniPlayerView configureWithTitle:song.title
                                     artist:song.artistName
                                 deviceText:deviceText
                                   coverURL:song.coverURL
                                 coverImage:pm.currentCoverImage
                            accentBackColor:pm.currentDominantColor
                                 isFavorite:NO];
    [self syncMiniPlayerState];
    [self syncMiniPlayerProgress];
    [self syncMiniPlayerFavorite];
}

- (void)syncMiniPlayerState {
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    [self.miniPlayerView setPlaying:(pm.state == SPPlayerStatePlaying)];
}

- (void)syncMiniPlayerProgress {
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    [self.miniPlayerView updateProgress:pm.progress];
}

- (void)syncMiniPlayerFavorite {
    SPSongModel *song = [SPMusicPlayerManager sharedManager].currentSong;
    if (!song) return;
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    __weak typeof(self) weakSelf = self;
    [[SPDatabaseManager sharedManager] isFavoriteTargetType:SPFavoriteTargetTypeSong targetId:song.songId userId:uid completion:^(BOOL isFav) {
        [weakSelf.miniPlayerView setFavorite:isFav];
    }];
}

#pragma mark - 弹窗与抽屉

- (void)presentCreateActionSheet {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"创建" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"歌单 · 创建包含歌曲的个人歌单" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [weakSelf presentCreatePlaylistDialog];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"共建歌单 · 暂不支持" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [SPToastView showMessage:@"当前版本暂不支持共建歌单"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)presentCreatePlaylistDialog {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"新建歌单"
                                                                   message:@"给你的新歌单起一个名字"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField * _Nonnull textField) {
        textField.placeholder = @"例如：深夜循环";
    }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"创建" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        NSString *name = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (name.length == 0) return;
        SPPlaylistModel *pl = [[SPPlaylistModel alloc] init];
        pl.playlistId = [[NSUUID UUID] UUIDString];
        pl.userId = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
        pl.name = name;
        pl.creatorName = weakSelf.username;
        pl.isUserCreated = YES;
        pl.songCount = 0;
        pl.createdAt = [[NSDate date] timeIntervalSince1970];
        pl.updatedAt = pl.createdAt;
        [[SPDatabaseManager sharedManager] createPlaylist:pl completion:^(BOOL success) {
            if (success) {
                [SPToastView showMessage:[NSString stringWithFormat:@"已创建歌单「%@」", name]];
                [weakSelf selectTabAtIndex:SPMainTabIndexLibrary];
            }
        }];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)presentDrawerMenu {
    NSString *displayName = [SPUserService sharedService].currentUser.nickname ?: self.username;
    SPDrawerMenuViewController *drawer = [[SPDrawerMenuViewController alloc] initWithUsername:displayName];
    __weak typeof(self) weakSelf = self;

    drawer.onTapProfile = ^{
        SPProfileViewController *profileVC = [[SPProfileViewController alloc] initWithUsername:displayName];
        [weakSelf pushViewControllerInCurrentTab:profileVC];
    };
    drawer.onTapRecent = ^{
        [weakSelf pushViewControllerInCurrentTab:[[SPRecentPlaysViewController alloc] init]];
    };
    drawer.onTapDownloads = ^{
        [weakSelf pushViewControllerInCurrentTab:[[SPDownloadViewController alloc] init]];
    };
    drawer.onTapSettings = ^{
        SPSettingsViewController *settingsVC = [[SPSettingsViewController alloc] init];
        settingsVC.onLogout = ^{
            if (weakSelf.onLogout) weakSelf.onLogout();
        };
        [weakSelf pushViewControllerInCurrentTab:settingsVC];
    };
    drawer.onLogout = ^{
        if (weakSelf.onLogout) weakSelf.onLogout();
    };

    [drawer showInParentViewController:self];
}

- (void)pushViewControllerInCurrentTab:(UIViewController *)viewController {
    if ([self.selectedViewController isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)self.selectedViewController;
        [nav pushViewController:viewController animated:YES];
    }
}

@end
