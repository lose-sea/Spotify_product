//
//  SPRecentPlaysViewController.m
//  Spotify_MusicPlayer
//

#import "SPRecentPlaysViewController.h"
#import "SPSongRowCell.h"
#import "SPDatabaseManager.h"
#import "SPUserService.h"
#import "SPMusicPlayerManager.h"
#import "SPDownloadManager.h"
#import "SPConstants.h"
#import <Masonry/Masonry.h>

@interface SPRecentPlaysViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, copy) NSArray<SPPlayHistoryModel *> *items;
@end

@implementation SPRecentPlaysViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"最近播放";
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = [UIColor systemBackgroundColor];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 64.0;
    self.tableView.contentInset = UIEdgeInsetsMake(6.0, 0, 145.0, 0);
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.tableView registerClass:[SPSongRowCell class] forCellReuseIdentifier:@"SongCell"];
    [self.view addSubview:self.tableView];
    [self.tableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.view);
    }];

    self.emptyLabel = [[UILabel alloc] init];
    self.emptyLabel.text = @"暂无播放记录\n点击任意歌曲即可开始收听";
    self.emptyLabel.font = [UIFont systemFontOfSize:14.5];
    self.emptyLabel.textColor = [UIColor secondaryLabelColor];
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.numberOfLines = 2;
    [self.view addSubview:self.emptyLabel];
    [self.emptyLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(self.view);
    }];

    [self loadHistory];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
    [self loadHistory];
}

- (void)loadHistory {
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    __weak typeof(self) weakSelf = self;
    [[SPDatabaseManager sharedManager] fetchPlayHistoryForUserId:uid limit:50 completion:^(NSArray<SPPlayHistoryModel *> *items) {
        NSMutableArray *valid = [NSMutableArray array];
        for (SPPlayHistoryModel *m in items) {
            if (m.song) [valid addObject:m];
        }
        weakSelf.items = [valid copy];
        weakSelf.emptyLabel.hidden = (weakSelf.items.count > 0);
        [weakSelf.tableView reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SPSongRowCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SongCell" forIndexPath:indexPath];
    SPSongModel *song = self.items[indexPath.row].song;
    BOOL isCurrent = [[SPMusicPlayerManager sharedManager].currentSong.songId isEqualToString:song.songId];
    BOOL isDownloaded = ([[SPDownloadManager sharedManager] localAudioFilePathForSongId:song.songId] != nil);
    [cell configureWithSong:song isPlayingNow:isCurrent isDownloaded:isDownloaded indexLabel:nil];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSMutableArray<SPSongModel *> *queue = [NSMutableArray array];
    for (SPPlayHistoryModel *m in self.items) {
        if (m.song) [queue addObject:m.song];
    }
    SPSongModel *selected = self.items[indexPath.row].song;
    [[SPMusicPlayerManager sharedManager] playSong:selected inQueue:queue];
    [tableView reloadData];
}

@end
