//
//  SPLibraryViewController.m
//  Spotify_MusicPlayer
//

#import "SPLibraryViewController.h"
#import "SPMediaDetailViewController.h"
#import "SPDatabaseManager.h"
#import "SPDownloadManager.h"
#import "SPMusicService.h"
#import "SPUserService.h"
#import "SPConstants.h"
#import "UIImageView+SPCover.h"
#import <Masonry/Masonry.h>

@interface SPLibraryRowCell : UITableViewCell
@property (nonatomic, strong) UIImageView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@end

@implementation SPLibraryRowCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        self.coverView = [[UIImageView alloc] init];
        self.coverView.contentMode = UIViewContentModeScaleAspectFill;
        self.coverView.clipsToBounds = YES;
        [self.contentView addSubview:self.coverView];

        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
        self.titleLabel.textColor = [UIColor labelColor];
        [self.contentView addSubview:self.titleLabel];

        self.subtitleLabel = [[UILabel alloc] init];
        self.subtitleLabel.font = [UIFont systemFontOfSize:13.5];
        self.subtitleLabel.textColor = [UIColor secondaryLabelColor];
        [self.contentView addSubview:self.subtitleLabel];

        [self.coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.contentView).offset(SPPageHorizontalMargin);
            make.centerY.equalTo(self.contentView);
            make.width.height.mas_equalTo(60.0);
        }];

        [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.coverView.mas_right).offset(14.0);
            make.right.equalTo(self.contentView).offset(-SPPageHorizontalMargin);
            make.bottom.equalTo(self.contentView.mas_centerY).offset(-1.0);
        }];

        [self.subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.equalTo(self.titleLabel);
            make.top.equalTo(self.contentView.mas_centerY).offset(3.0);
        }];
    }
    return self;
}
@end

@interface SPLibraryViewController () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, copy) NSString *username;
@property (nonatomic, strong) UIButton *avatarButton;
@property (nonatomic, assign) NSInteger filterIndex; // 0=全部, 1=歌单, 2=艺人
@property (nonatomic, copy) NSArray<UIButton *> *chipButtons;
@property (nonatomic, strong) UITableView *tableView;

@property (nonatomic, assign) NSInteger likedSongsCount;
@property (nonatomic, assign) NSInteger downloadedCount;
@property (nonatomic, copy) NSArray<SPPlaylistModel *> *userPlaylists;
@property (nonatomic, copy) NSArray<SPArtistModel *> *featuredArtists;

@end

@implementation SPLibraryViewController

- (instancetype)initWithUsername:(NSString *)username {
    self = [super init];
    if (self) {
        _username = [username copy] ?: @"lose_sea";
        _userPlaylists = @[];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    self.featuredArtists = @[];
    [self setupUI];
    [self bindNotifications];
    [self reloadLibraryData];
    [self loadRealArtists];
}

- (void)loadRealArtists {
    __weak typeof(self) weakSelf = self;
    [[SPMusicService sharedService] fetchTopArtistsWithLimit:8 completion:^(NSArray<SPArtistModel *> *artists, SPDataSourceType source, NSError * _Nullable error) {
        if (artists.count > 0) {
            weakSelf.featuredArtists = artists;
            [weakSelf.tableView reloadData];
        }
    }];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:animated];
    [self refreshAvatarInitial];
    [self reloadLibraryData];
}

- (void)refreshAvatarInitial {
    SPUserModel *u = [SPUserService sharedService].currentUser;
    NSString *name = u.nickname.length > 0 ? u.nickname : (u.username.length > 0 ? u.username : self.username);
    NSString *initial = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"L";
    [self.avatarButton setTitle:initial forState:UIControlStateNormal];
}

- (void)bindNotifications {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(reloadLibraryData) name:SPLibraryDidUpdateNotification object:nil];
    [nc addObserver:self selector:@selector(reloadLibraryData) name:SPFavoritesDidUpdateNotification object:nil];
    [nc addObserver:self selector:@selector(reloadLibraryData) name:SPDownloadDidUpdateNotification object:nil];
}

- (void)setupUI {
    UIView *header = [[UIView alloc] init];
    [self.view addSubview:header];

    UIButton *avatarBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.avatarButton = avatarBtn;
    avatarBtn.backgroundColor = [UIColor colorWithRed:200.0/255.0 green:122.0/255.0 blue:77.0/255.0 alpha:1.0];
    [avatarBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    avatarBtn.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightBold];
    avatarBtn.layer.cornerRadius = 17.0;
    [avatarBtn addTarget:self action:@selector(handleAvatarTapped) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:avatarBtn];
    [self refreshAvatarInitial];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = @"音乐库";
    titleLabel.font = [UIFont systemFontOfSize:24.0 weight:UIFontWeightBold];
    titleLabel.textColor = [UIColor labelColor];
    [header addSubview:titleLabel];

    UIButton *addBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [addBtn setImage:[UIImage systemImageNamed:@"plus"] forState:UIControlStateNormal];
    addBtn.tintColor = [UIColor labelColor];
    [addBtn addTarget:self action:@selector(handleCreateTapped) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:addBtn];

    UIStackView *chipStack = [[UIStackView alloc] init];
    chipStack.axis = UILayoutConstraintAxisHorizontal;
    chipStack.spacing = 8.0;
    [header addSubview:chipStack];

    NSArray<NSString *> *chipTitles = @[@"全部", @"歌单", @"艺人"];
    NSMutableArray<UIButton *> *btns = [NSMutableArray array];
    for (NSInteger i = 0; i < (NSInteger)chipTitles.count; i++) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.tag = i;
        [btn setTitle:chipTitles[i] forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightMedium];
        btn.layer.cornerRadius = 15.0;
        btn.contentEdgeInsets = UIEdgeInsetsMake(0, 16.0, 0, 16.0);
        [btn addTarget:self action:@selector(handleChipTapped:) forControlEvents:UIControlEventTouchUpInside];
        [btn mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(30.0);
        }];
        [chipStack addArrangedSubview:btn];
        [btns addObject:btn];
    }
    self.chipButtons = [btns copy];
    [self refreshChipAppearance];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = [UIColor systemBackgroundColor];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 76.0;
    self.tableView.contentInset = UIEdgeInsetsMake(6.0, 0, 145.0, 0);
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.tableView registerClass:[SPLibraryRowCell class] forCellReuseIdentifier:@"LibCell"];
    [self.view addSubview:self.tableView];

    [header mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop);
        make.left.right.equalTo(self.view);
    }];

    [avatarBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(header).offset(10.0);
        make.left.equalTo(header).offset(SPPageHorizontalMargin);
        make.width.height.mas_equalTo(34.0);
    }];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatarBtn.mas_right).offset(12.0);
        make.centerY.equalTo(avatarBtn);
    }];

    [addBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(header).offset(-SPPageHorizontalMargin);
        make.centerY.equalTo(avatarBtn);
        make.width.height.mas_equalTo(34.0);
    }];

    [chipStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(avatarBtn.mas_bottom).offset(14.0);
        make.left.equalTo(header).offset(SPPageHorizontalMargin);
        make.bottom.equalTo(header).offset(-10.0);
    }];

    [self.tableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(header.mas_bottom);
        make.left.right.bottom.equalTo(self.view);
    }];
}

- (void)refreshChipAppearance {
    for (UIButton *btn in self.chipButtons) {
        BOOL sel = (btn.tag == self.filterIndex);
        btn.backgroundColor = sel ? SPBrandGreenColor() : [UIColor secondarySystemBackgroundColor];
        [btn setTitleColor:(sel ? [UIColor blackColor] : [UIColor labelColor]) forState:UIControlStateNormal];
    }
}

- (void)reloadLibraryData {
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    self.downloadedCount = [SPDownloadManager sharedManager].allDownloads.count;
    __weak typeof(self) weakSelf = self;
    [[SPDatabaseManager sharedManager] fetchFavoriteSongsForUserId:uid completion:^(NSArray<SPSongModel *> *songs) {
        weakSelf.likedSongsCount = songs.count;
        [weakSelf.tableView reloadData];
    }];
    [[SPDatabaseManager sharedManager] fetchPlaylistsForUserId:uid completion:^(NSArray<SPPlaylistModel *> *playlists) {
        weakSelf.userPlaylists = playlists;
        [weakSelf.tableView reloadData];
    }];
}

#pragma mark - Actions

- (void)handleAvatarTapped { if (self.onTapAvatar) self.onTapAvatar(); }
- (void)handleCreateTapped { if (self.onTapCreatePlaylist) self.onTapCreatePlaylist(); }
- (void)handleChipTapped:(UIButton *)sender {
    self.filterIndex = sender.tag;
    [self refreshChipAppearance];
    [self.tableView reloadData];
}

#pragma mark - UITableViewDataSource & Delegate

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 3; // 0=固定置顶(我喜欢的歌曲/已下载), 1=自建歌单, 2=艺人
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) {
        return (self.filterIndex == 2) ? 0 : 2;
    }
    if (section == 1) {
        return (self.filterIndex == 2) ? 0 : self.userPlaylists.count;
    }
    return (self.filterIndex == 1) ? 0 : self.featuredArtists.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SPLibraryRowCell *cell = [tableView dequeueReusableCellWithIdentifier:@"LibCell" forIndexPath:indexPath];
    if (indexPath.section == 0) {
        cell.coverView.layer.cornerRadius = SPCardCornerRadius;
        cell.coverView.contentMode = UIViewContentModeCenter;
        cell.coverView.tintColor = [UIColor whiteColor];
        if (indexPath.row == 0) {
            cell.coverView.backgroundColor = [UIColor colorWithRed:80.0/255.0 green:56.0/255.0 blue:160.0/255.0 alpha:1.0];
            cell.coverView.image = [UIImage systemImageNamed:@"heart.fill"];
            cell.titleLabel.text = @"我喜欢的歌曲";
            cell.subtitleLabel.text = [NSString stringWithFormat:@"歌单・%ld 首歌曲", (long)self.likedSongsCount];
        } else {
            cell.coverView.backgroundColor = [UIColor colorWithRed:18.0/255.0 green:114.0/255.0 blue:76.0/255.0 alpha:1.0];
            cell.coverView.image = [UIImage systemImageNamed:@"arrow.down.circle.fill"];
            cell.titleLabel.text = @"已下载的音乐";
            cell.subtitleLabel.text = [NSString stringWithFormat:@"离线播放・%ld 项", (long)self.downloadedCount];
        }
    } else if (indexPath.section == 1) {
        SPPlaylistModel *pl = self.userPlaylists[indexPath.row];
        cell.coverView.layer.cornerRadius = SPCardCornerRadius;
        cell.coverView.backgroundColor = [UIColor secondarySystemBackgroundColor];
        if (pl.coverURL.length > 0) {
            cell.coverView.contentMode = UIViewContentModeScaleAspectFill;
            [cell.coverView sp_setCoverURL:pl.coverURL dimension:300 placeholder:[UIImage systemImageNamed:@"music.note.list"] completion:nil];
        } else {
            cell.coverView.contentMode = UIViewContentModeCenter;
            cell.coverView.tintColor = [UIColor secondaryLabelColor];
            cell.coverView.image = [UIImage systemImageNamed:@"music.note.list"];
        }
        cell.titleLabel.text = pl.name;
        cell.subtitleLabel.text = [NSString stringWithFormat:@"歌单・%@・%ld 首", self.username, (long)pl.songCount];
    } else {
        SPArtistModel *ar = self.featuredArtists[indexPath.row];
        cell.coverView.layer.cornerRadius = 30.0;
        cell.coverView.backgroundColor = [UIColor tertiarySystemBackgroundColor];
        cell.coverView.contentMode = UIViewContentModeScaleAspectFill;
        [cell.coverView sp_setCoverURL:ar.avatarURL dimension:300 placeholder:[UIImage systemImageNamed:@"person.fill"] completion:nil];
        cell.titleLabel.text = ar.name;
        cell.subtitleLabel.text = @"艺人";
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        if (indexPath.row == 0) {
            [self.navigationController pushViewController:[SPMediaDetailViewController likedSongsViewController] animated:YES];
        } else if (self.onTapDownloads) {
            self.onTapDownloads();
        }
    } else if (indexPath.section == 1) {
        SPPlaylistModel *pl = self.userPlaylists[indexPath.row];
        [self.navigationController pushViewController:[SPMediaDetailViewController detailWithLocalPlaylist:pl] animated:YES];
    } else {
        SPArtistModel *ar = self.featuredArtists[indexPath.row];
        [self.navigationController pushViewController:[SPMediaDetailViewController detailWithArtist:ar] animated:YES];
    }
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
    return indexPath.section == 1;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete && indexPath.section == 1) {
        SPPlaylistModel *pl = self.userPlaylists[indexPath.row];
        [[SPDatabaseManager sharedManager] deletePlaylist:pl.playlistId completion:nil];
    }
}

@end
