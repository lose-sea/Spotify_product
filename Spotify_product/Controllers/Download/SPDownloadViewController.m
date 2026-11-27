//
//  SPDownloadViewController.m
//  Spotify_MusicPlayer
//

#import "SPDownloadViewController.h"
#import "SPDownloadManager.h"
#import "SPMusicPlayerManager.h"
#import "SPConstants.h"
#import "UIImageView+SPCover.h"
#import <Masonry/Masonry.h>

@interface SPDownloadCell : UITableViewCell
@property (nonatomic, strong) UIImageView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIProgressView *progressView;
@property (nonatomic, strong) UIButton *actionButton;
@property (nonatomic, copy, nullable) void (^onTapAction)(void);
@end

@implementation SPDownloadCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        self.coverView = [[UIImageView alloc] init];
        self.coverView.backgroundColor = [UIColor secondarySystemBackgroundColor];
        self.coverView.layer.cornerRadius = SPCardCornerRadius;
        self.coverView.clipsToBounds = YES;
        self.coverView.contentMode = UIViewContentModeScaleAspectFill;
        [self.contentView addSubview:self.coverView];

        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
        self.titleLabel.textColor = [UIColor labelColor];
        [self.contentView addSubview:self.titleLabel];

        self.statusLabel = [[UILabel alloc] init];
        self.statusLabel.font = [UIFont systemFontOfSize:12.5];
        self.statusLabel.textColor = [UIColor secondaryLabelColor];
        [self.contentView addSubview:self.statusLabel];

        self.progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
        self.progressView.progressTintColor = SPBrandGreenColor();
        [self.contentView addSubview:self.progressView];

        self.actionButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.actionButton.tintColor = [UIColor labelColor];
        [self.actionButton addTarget:self action:@selector(handleAction) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.actionButton];

        [self.coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.contentView).offset(SPPageHorizontalMargin);
            make.centerY.equalTo(self.contentView);
            make.width.height.mas_equalTo(48.0);
        }];
        [self.actionButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self.contentView).offset(-12.0);
            make.centerY.equalTo(self.contentView);
            make.width.height.mas_equalTo(38.0);
        }];
        [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.coverView.mas_right).offset(12.0);
            make.right.equalTo(self.actionButton.mas_left).offset(-8.0);
            make.top.equalTo(self.coverView).offset(2.0);
        }];
        [self.statusLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.equalTo(self.titleLabel);
            make.top.equalTo(self.titleLabel.mas_bottom).offset(4.0);
        }];
        [self.progressView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.equalTo(self.titleLabel);
            make.top.equalTo(self.statusLabel.mas_bottom).offset(6.0);
        }];
    }
    return self;
}
- (void)handleAction { if (self.onTapAction) self.onTapAction(); }
@end

@interface SPDownloadViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, copy) NSArray<SPDownloadModel *> *downloads;
@end

@implementation SPDownloadViewController

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"下载内容";
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = [UIColor systemBackgroundColor];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 76.0;
    self.tableView.contentInset = UIEdgeInsetsMake(6.0, 0, 145.0, 0);
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.tableView registerClass:[SPDownloadCell class] forCellReuseIdentifier:@"DLCell"];
    [self.view addSubview:self.tableView];
    [self.tableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.view);
    }];

    self.emptyLabel = [[UILabel alloc] init];
    self.emptyLabel.text = @"暂无下载歌曲\n在播放器或歌曲菜单点击「下载」即可离线收听";
    self.emptyLabel.font = [UIFont systemFontOfSize:14.5];
    self.emptyLabel.textColor = [UIColor secondaryLabelColor];
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.numberOfLines = 2;
    [self.view addSubview:self.emptyLabel];
    [self.emptyLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(self.view);
        make.left.equalTo(self.view).offset(32.0);
        make.right.equalTo(self.view).offset(-32.0);
    }];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadData) name:SPDownloadDidUpdateNotification object:nil];
    [self reloadData];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
}

- (void)reloadData {
    self.downloads = [[SPDownloadManager sharedManager] allDownloads];
    self.emptyLabel.hidden = (self.downloads.count > 0);
    [self.tableView reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.downloads.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SPDownloadCell *cell = [tableView dequeueReusableCellWithIdentifier:@"DLCell" forIndexPath:indexPath];
    SPDownloadModel *item = self.downloads[indexPath.row];
    cell.titleLabel.text = item.song.title ?: item.songId;
    [cell.coverView sp_setCoverURL:item.song.coverURL dimension:300 placeholder:[UIImage systemImageNamed:@"music.note"] completion:nil];

    if (item.status == SPDownloadStatusCompleted) {
        cell.statusLabel.text = [NSString stringWithFormat:@"已下载・%@", item.song.artistName ?: @""];
        cell.statusLabel.textColor = SPBrandGreenColor();
        cell.progressView.hidden = YES;
        [cell.actionButton setImage:[UIImage systemImageNamed:@"play.circle.fill"] forState:UIControlStateNormal];
        cell.actionButton.tintColor = SPBrandGreenColor();
    } else if (item.status == SPDownloadStatusDownloading) {
        cell.statusLabel.text = [NSString stringWithFormat:@"下载中 %.0f%%", item.progress * 100.0];
        cell.statusLabel.textColor = [UIColor secondaryLabelColor];
        cell.progressView.hidden = NO;
        cell.progressView.progress = item.progress;
        [cell.actionButton setImage:[UIImage systemImageNamed:@"pause.circle"] forState:UIControlStateNormal];
        cell.actionButton.tintColor = [UIColor labelColor];
    } else if (item.status == SPDownloadStatusPaused) {
        cell.statusLabel.text = [NSString stringWithFormat:@"已暂停 %.0f%%", item.progress * 100.0];
        cell.statusLabel.textColor = [UIColor secondaryLabelColor];
        cell.progressView.hidden = NO;
        cell.progressView.progress = item.progress;
        [cell.actionButton setImage:[UIImage systemImageNamed:@"arrow.clockwise.circle"] forState:UIControlStateNormal];
        cell.actionButton.tintColor = [UIColor labelColor];
    } else {
        cell.statusLabel.text = item.errorMessage ?: @"等待下载";
        cell.statusLabel.textColor = (item.status == SPDownloadStatusFailed) ? [UIColor systemRedColor] : [UIColor secondaryLabelColor];
        cell.progressView.hidden = YES;
        [cell.actionButton setImage:[UIImage systemImageNamed:@"arrow.clockwise.circle"] forState:UIControlStateNormal];
        cell.actionButton.tintColor = [UIColor labelColor];
    }

    cell.onTapAction = ^{
        if (item.status == SPDownloadStatusCompleted && item.song) {
            [[SPMusicPlayerManager sharedManager] playSong:item.song inQueue:@[item.song]];
        } else if (item.status == SPDownloadStatusDownloading) {
            [[SPDownloadManager sharedManager] pauseDownloadForSongId:item.songId];
        } else {
            [[SPDownloadManager sharedManager] resumeDownloadForSongId:item.songId];
        }
    };
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    SPDownloadModel *item = self.downloads[indexPath.row];
    if (item.status == SPDownloadStatusCompleted && item.song) {
        NSMutableArray<SPSongModel *> *completedSongs = [NSMutableArray array];
        for (SPDownloadModel *d in self.downloads) {
            if (d.status == SPDownloadStatusCompleted && d.song) {
                [completedSongs addObject:d.song];
            }
        }
        [[SPMusicPlayerManager sharedManager] playSong:item.song inQueue:completedSongs];
    }
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
    return YES;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        SPDownloadModel *item = self.downloads[indexPath.row];
        [[SPDownloadManager sharedManager] deleteDownloadForSongId:item.songId];
    }
}

@end
