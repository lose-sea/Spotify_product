//
//  SPMediaDetailViewController.m
//  Spotify_MusicPlayer
//

#import "SPMediaDetailViewController.h"
#import "SPSongRowCell.h"
#import "SPMusicService.h"
#import "SPMusicPlayerManager.h"
#import "SPDownloadManager.h"
#import "SPDatabaseManager.h"
#import "SPUserService.h"
#import "SPThemeManager.h"
#import "SPConstants.h"
#import "UIImageView+SPCover.h"
#import "SPToastView.h"
#import <Masonry/Masonry.h>

@interface SPMediaDetailViewController () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, assign) SPMediaDetailKind kind;
@property (nonatomic, strong, nullable) SPPlaylistModel *playlist;
@property (nonatomic, strong, nullable) SPAlbumModel *album;
@property (nonatomic, strong, nullable) SPArtistModel *artist;
@property (nonatomic, copy) NSArray<SPSongModel *> *songs;

@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIView *headerContainer;
@property (nonatomic, strong) CAGradientLayer *headerGradient;
@property (nonatomic, strong) UIImageView *coverImageView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIButton *playAllButton;
@property (nonatomic, strong) UIActivityIndicatorView *loadingIndicator;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) UIColor *headerDominantColor;

@end

@implementation SPMediaDetailViewController

+ (instancetype)likedSongsViewController {
    SPMediaDetailViewController *vc = [[SPMediaDetailViewController alloc] init];
    vc.kind = SPMediaDetailKindLikedSongs;
    vc.headerDominantColor = [UIColor colorWithRed:80.0/255.0 green:56.0/255.0 blue:160.0/255.0 alpha:1.0];
    return vc;
}

+ (instancetype)detailWithLocalPlaylist:(SPPlaylistModel *)playlist {
    SPMediaDetailViewController *vc = [[SPMediaDetailViewController alloc] init];
    vc.kind = SPMediaDetailKindLocalPlaylist;
    vc.playlist = playlist;
    vc.headerDominantColor = [UIColor colorWithRed:180.0/255.0 green:0.0/255.0 blue:106.0/255.0 alpha:1.0];
    return vc;
}

+ (instancetype)detailWithOnlinePlaylist:(SPPlaylistModel *)playlist {
    SPMediaDetailViewController *vc = [[SPMediaDetailViewController alloc] init];
    vc.kind = SPMediaDetailKindOnlinePlaylist;
    vc.playlist = playlist;
    vc.headerDominantColor = [UIColor colorWithRed:30.0/255.0 green:96.0/255.0 blue:116.0/255.0 alpha:1.0];
    return vc;
}

+ (instancetype)detailWithAlbum:(SPAlbumModel *)album {
    SPMediaDetailViewController *vc = [[SPMediaDetailViewController alloc] init];
    vc.kind = SPMediaDetailKindAlbum;
    vc.album = album;
    vc.headerDominantColor = [UIColor colorWithRed:132.0/255.0 green:62.0/255.0 blue:46.0/255.0 alpha:1.0];
    return vc;
}

+ (instancetype)detailWithArtist:(SPArtistModel *)artist {
    SPMediaDetailViewController *vc = [[SPMediaDetailViewController alloc] init];
    vc.kind = SPMediaDetailKindArtist;
    vc.artist = artist;
    vc.headerDominantColor = [UIColor colorWithRed:42.0/255.0 green:104.0/255.0 blue:78.0/255.0 alpha:1.0];
    return vc;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.songs = @[];
    [self setupUI];
    [self bindNotifications];
    [self loadData];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
    UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
    [appearance configureWithTransparentBackground];
    self.navigationController.navigationBar.standardAppearance = appearance;
    self.navigationController.navigationBar.scrollEdgeAppearance = appearance;
    self.navigationController.navigationBar.tintColor = [UIColor labelColor];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.headerGradient.frame = self.headerContainer.bounds;
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateHeaderGradient];
    }
}

#pragma mark - UI

- (void)setupUI {
    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = [UIColor systemBackgroundColor];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 64.0;
    self.tableView.contentInset = UIEdgeInsetsMake(0, 0, 145.0, 0);
    self.tableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.tableView registerClass:[SPSongRowCell class] forCellReuseIdentifier:@"SongCell"];
    [self.view addSubview:self.tableView];
    [self.tableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.view);
    }];

    CGFloat w = CGRectGetWidth([UIScreen mainScreen].bounds);
    self.headerContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 390.0)];
    self.headerGradient = [CAGradientLayer layer];
    self.headerGradient.startPoint = CGPointMake(0.5, 0.0);
    self.headerGradient.endPoint = CGPointMake(0.5, 1.0);
    [self.headerContainer.layer insertSublayer:self.headerGradient atIndex:0];

    self.coverImageView = [[UIImageView alloc] init];
    self.coverImageView.backgroundColor = [UIColor secondarySystemBackgroundColor];
    self.coverImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.coverImageView.clipsToBounds = YES;
    self.coverImageView.layer.cornerRadius = (self.kind == SPMediaDetailKindArtist) ? 95.0 : 6.0;
    self.coverImageView.layer.shadowColor = [UIColor blackColor].CGColor;
    self.coverImageView.layer.shadowOpacity = 0.35;
    self.coverImageView.layer.shadowRadius = 14.0;
    [self.headerContainer addSubview:self.coverImageView];

    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.font = [UIFont systemFontOfSize:24.0 weight:UIFontWeightBold];
    self.titleLabel.textColor = [UIColor labelColor];
    self.titleLabel.numberOfLines = 2;
    [self.headerContainer addSubview:self.titleLabel];

    self.subtitleLabel = [[UILabel alloc] init];
    self.subtitleLabel.font = [UIFont systemFontOfSize:13.5];
    self.subtitleLabel.textColor = [UIColor secondaryLabelColor];
    self.subtitleLabel.numberOfLines = 2;
    [self.headerContainer addSubview:self.subtitleLabel];

    self.playAllButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.playAllButton.backgroundColor = SPBrandGreenColor();
    UIImageSymbolConfiguration *playCfg = [UIImageSymbolConfiguration configurationWithPointSize:20.0 weight:UIImageSymbolWeightBold];
    [self.playAllButton setImage:[UIImage systemImageNamed:@"play.fill" withConfiguration:playCfg] forState:UIControlStateNormal];
    self.playAllButton.tintColor = [UIColor blackColor];
    self.playAllButton.layer.cornerRadius = 26.0;
    [self.playAllButton addTarget:self action:@selector(handlePlayAll) forControlEvents:UIControlEventTouchUpInside];
    [self.headerContainer addSubview:self.playAllButton];

    [self.coverImageView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.headerContainer).offset(92.0);
        make.centerX.equalTo(self.headerContainer);
        make.width.height.mas_equalTo(190.0);
    }];

    [self.playAllButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.headerContainer).offset(-SPPageHorizontalMargin);
        make.bottom.equalTo(self.headerContainer).offset(-14.0);
        make.width.height.mas_equalTo(52.0);
    }];

    [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.coverImageView.mas_bottom).offset(18.0);
        make.left.equalTo(self.headerContainer).offset(SPPageHorizontalMargin);
        make.right.equalTo(self.playAllButton.mas_left).offset(-12.0);
    }];

    [self.subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.titleLabel.mas_bottom).offset(6.0);
        make.left.right.equalTo(self.titleLabel);
    }];

    self.tableView.tableHeaderView = self.headerContainer;

    self.loadingIndicator = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.loadingIndicator.hidesWhenStopped = YES;
    [self.view addSubview:self.loadingIndicator];
    [self.loadingIndicator mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self.view);
        make.top.equalTo(self.view).offset(440.0);
    }];

    self.emptyLabel = [[UILabel alloc] init];
    self.emptyLabel.text = @"暂无歌曲\n去主页或搜索页添加喜欢的音乐吧";
    self.emptyLabel.font = [UIFont systemFontOfSize:14.5];
    self.emptyLabel.textColor = [UIColor secondaryLabelColor];
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.numberOfLines = 2;
    self.emptyLabel.hidden = YES;
    [self.view addSubview:self.emptyLabel];
    [self.emptyLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self.view);
        make.top.equalTo(self.view).offset(430.0);
        make.left.equalTo(self.view).offset(32.0);
        make.right.equalTo(self.view).offset(-32.0);
    }];

    [self configureHeaderDisplay];
    [self updateHeaderGradient];
}

- (void)configureHeaderDisplay {
    NSString *coverURL = nil;
    if (self.kind == SPMediaDetailKindLikedSongs) {
        self.titleLabel.text = @"我喜欢的歌曲";
        self.subtitleLabel.text = [NSString stringWithFormat:@"%lu 首歌曲", (unsigned long)self.songs.count];
        self.coverImageView.backgroundColor = [UIColor colorWithRed:80.0/255.0 green:56.0/255.0 blue:160.0/255.0 alpha:1.0];
        self.coverImageView.contentMode = UIViewContentModeCenter;
        self.coverImageView.tintColor = [UIColor whiteColor];
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:64.0 weight:UIImageSymbolWeightBold];
        self.coverImageView.image = [UIImage systemImageNamed:@"heart.fill" withConfiguration:cfg];
    } else if (self.kind == SPMediaDetailKindLocalPlaylist || self.kind == SPMediaDetailKindOnlinePlaylist) {
        self.titleLabel.text = self.playlist.name ?: @"歌单";
        NSString *creator = self.playlist.creatorName.length > 0 ? self.playlist.creatorName : ([SPUserService sharedService].currentUser.nickname ?: @"我");
        self.subtitleLabel.text = [NSString stringWithFormat:@"歌单・%@・%lu 首歌曲", creator, (unsigned long)MAX(self.songs.count, (NSUInteger)self.playlist.songCount)];
        coverURL = self.playlist.coverURL;
    } else if (self.kind == SPMediaDetailKindAlbum) {
        self.titleLabel.text = self.album.name ?: @"专辑";
        self.subtitleLabel.text = [NSString stringWithFormat:@"专辑・%@", self.album.artistName ?: @"艺人"];
        coverURL = self.album.coverURL;
    } else if (self.kind == SPMediaDetailKindArtist) {
        self.titleLabel.text = self.artist.name ?: @"艺人";
        self.subtitleLabel.text = [NSString stringWithFormat:@"热门歌曲・%lu 首", (unsigned long)self.songs.count];
        coverURL = self.artist.avatarURL;
    }

    if (coverURL.length > 0) {
        __weak typeof(self) weakSelf = self;
        [self.coverImageView sp_setCoverURL:coverURL dimension:600 placeholder:[UIImage systemImageNamed:@"music.note"] completion:^(UIImage * _Nullable image) {
            if (image) {
                weakSelf.headerDominantColor = [SPThemeManager dominantColorFromImage:image];
                [weakSelf updateHeaderGradient];
            }
        }];
    } else if (self.kind != SPMediaDetailKindLikedSongs) {
        self.coverImageView.contentMode = UIViewContentModeCenter;
        self.coverImageView.tintColor = [UIColor secondaryLabelColor];
        self.coverImageView.image = [UIImage systemImageNamed:@"music.note.list"];
    }
}

- (void)updateHeaderGradient {
    self.headerGradient.colors = @[
        (id)self.headerDominantColor.CGColor,
        (id)[UIColor systemBackgroundColor].CGColor
    ];
}

#pragma mark - Data Loading

- (void)bindNotifications {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(reloadVisibleCells) name:SPPlayerSongDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(reloadVisibleCells) name:SPDownloadDidUpdateNotification object:nil];
    if (self.kind == SPMediaDetailKindLikedSongs || self.kind == SPMediaDetailKindLocalPlaylist) {
        [nc addObserver:self selector:@selector(loadData) name:SPFavoritesDidUpdateNotification object:nil];
        [nc addObserver:self selector:@selector(loadData) name:SPLibraryDidUpdateNotification object:nil];
    }
}

- (void)reloadVisibleCells {
    [self.tableView reloadData];
}

- (void)loadData {
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    __weak typeof(self) weakSelf = self;

    if (self.kind == SPMediaDetailKindLikedSongs) {
        [[SPDatabaseManager sharedManager] fetchFavoriteSongsForUserId:uid completion:^(NSArray<SPSongModel *> *songs) {
            weakSelf.songs = songs;
            weakSelf.emptyLabel.hidden = (songs.count > 0);
            [weakSelf configureHeaderDisplay];
            [weakSelf.tableView reloadData];
        }];
    } else if (self.kind == SPMediaDetailKindLocalPlaylist) {
        [[SPDatabaseManager sharedManager] fetchSongsInPlaylistId:self.playlist.playlistId completion:^(NSArray<SPSongModel *> *songs) {
            weakSelf.songs = songs;
            weakSelf.emptyLabel.hidden = (songs.count > 0);
            [weakSelf configureHeaderDisplay];
            [weakSelf.tableView reloadData];
        }];
    } else if (self.kind == SPMediaDetailKindOnlinePlaylist) {
        [self.loadingIndicator startAnimating];
        [[SPMusicService sharedService] fetchPlaylistDetailWithId:self.playlist.playlistId completion:^(SPPlaylistModel * _Nullable playlist, NSArray<SPSongModel *> *songs, NSError * _Nullable error) {
            [weakSelf.loadingIndicator stopAnimating];
            if (playlist) weakSelf.playlist = playlist;
            weakSelf.songs = songs;
            weakSelf.emptyLabel.hidden = (songs.count > 0);
            [weakSelf configureHeaderDisplay];
            [weakSelf.tableView reloadData];
        }];
    } else if (self.kind == SPMediaDetailKindAlbum) {
        [self.loadingIndicator startAnimating];
        [[SPMusicService sharedService] fetchAlbumDetailWithId:self.album.albumId completion:^(SPAlbumModel * _Nullable album, NSArray<SPSongModel *> *songs, NSError * _Nullable error) {
            [weakSelf.loadingIndicator stopAnimating];
            if (album) weakSelf.album = album;
            weakSelf.songs = songs;
            weakSelf.emptyLabel.hidden = (songs.count > 0);
            [weakSelf configureHeaderDisplay];
            [weakSelf.tableView reloadData];
        }];
    } else if (self.kind == SPMediaDetailKindArtist) {
        [self.loadingIndicator startAnimating];
        [[SPMusicService sharedService] fetchArtistDetailWithId:self.artist.artistId completion:^(SPArtistModel * _Nullable artist, NSArray<SPSongModel *> *hotSongs, NSError * _Nullable error) {
            [weakSelf.loadingIndicator stopAnimating];
            if (artist) weakSelf.artist = artist;
            weakSelf.songs = hotSongs;
            weakSelf.emptyLabel.hidden = (hotSongs.count > 0);
            [weakSelf configureHeaderDisplay];
            [weakSelf.tableView reloadData];
        }];
    }
}

#pragma mark - Actions

- (void)handlePlayAll {
    if (self.songs.count == 0) {
        [SPToastView showMessage:@"当前列表暂无可播放歌曲"];
        return;
    }
    [[SPMusicPlayerManager sharedManager] playSong:self.songs.firstObject inQueue:self.songs];
}

#pragma mark - UITableViewDataSource & Delegate

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.songs.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SPSongRowCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SongCell" forIndexPath:indexPath];
    SPSongModel *song = self.songs[indexPath.row];
    BOOL isCurrent = [[SPMusicPlayerManager sharedManager].currentSong.songId isEqualToString:song.songId];
    BOOL isDownloaded = ([[SPDownloadManager sharedManager] localAudioFilePathForSongId:song.songId] != nil);
    [cell configureWithSong:song
               isPlayingNow:isCurrent
               isDownloaded:isDownloaded
                 indexLabel:[NSString stringWithFormat:@"%ld", (long)(indexPath.row + 1)]];

    __weak typeof(self) weakSelf = self;
    cell.onTapMore = ^{
        [weakSelf showMoreMenuForSong:song];
    };
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    SPSongModel *song = self.songs[indexPath.row];
    [[SPMusicPlayerManager sharedManager] playSong:song inQueue:self.songs];
}

- (void)showMoreMenuForSong:(SPSongModel *)song {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:song.title message:song.artistName preferredStyle:UIAlertControllerStyleActionSheet];
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";

    [sheet addAction:[UIAlertAction actionWithTitle:@"下一首播放" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [[SPMusicPlayerManager sharedManager] enqueueNext:song];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"收藏到「我喜欢的歌曲」" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [[SPDatabaseManager sharedManager] saveSong:song];
        [[SPDatabaseManager sharedManager] setFavorite:YES targetType:SPFavoriteTargetTypeSong targetId:song.songId userId:uid completion:nil];
        [SPToastView showMessage:@"已添加到「我喜欢的歌曲」"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"下载离线音频" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [[SPDownloadManager sharedManager] enqueueSong:song];
    }]];
    if (self.kind == SPMediaDetailKindLocalPlaylist) {
        __weak typeof(self) weakSelf = self;
        [sheet addAction:[UIAlertAction actionWithTitle:@"从此歌单移除" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
            [[SPDatabaseManager sharedManager] removeSongId:song.songId fromPlaylistId:weakSelf.playlist.playlistId completion:nil];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

@end
