//
//  SPQueueSheetViewController.m
//  Spotify_MusicPlayer
//

#import "SPQueueSheetViewController.h"
#import "SPMusicPlayerManager.h"
#import "SPDownloadManager.h"
#import "SPSongRowCell.h"
#import "SPConstants.h"
#import <Masonry/Masonry.h>

@interface SPQueueSheetViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation SPQueueSheetViewController

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = @"播放队列";
    titleLabel.font = [UIFont systemFontOfSize:20.0 weight:UIFontWeightBold];
    titleLabel.textColor = [UIColor labelColor];
    [self.view addSubview:titleLabel];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [closeBtn setTitle:@"完成" forState:UIControlStateNormal];
    [closeBtn setTitleColor:SPBrandGreenColor() forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
    [closeBtn addTarget:self action:@selector(handleClose) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:closeBtn];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = [UIColor systemBackgroundColor];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 64.0;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.tableView registerClass:[SPSongRowCell class] forCellReuseIdentifier:@"SongCell"];
    [self.view addSubview:self.tableView];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(18.0);
        make.left.equalTo(self.view).offset(SPPageHorizontalMargin);
    }];

    [closeBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(titleLabel);
        make.right.equalTo(self.view).offset(-SPPageHorizontalMargin);
    }];

    [self.tableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(titleLabel.mas_bottom).offset(12.0);
        make.left.right.bottom.equalTo(self.view);
    }];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadQueue) name:SPPlayerSongDidChangeNotification object:nil];
}

- (void)reloadQueue {
    [self.tableView reloadData];
}

- (void)handleClose {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [SPMusicPlayerManager sharedManager].queue.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SPSongRowCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SongCell" forIndexPath:indexPath];
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    SPSongModel *song = pm.queue[indexPath.row];
    BOOL isCurrent = (indexPath.row == pm.currentIndex);
    BOOL isDownloaded = ([[SPDownloadManager sharedManager] localAudioFilePathForSongId:song.songId] != nil);
    [cell configureWithSong:song isPlayingNow:isCurrent isDownloaded:isDownloaded indexLabel:nil];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [[SPMusicPlayerManager sharedManager] playAtIndex:indexPath.row];
    [tableView reloadData];
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
    return indexPath.row != [SPMusicPlayerManager sharedManager].currentIndex;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        [[SPMusicPlayerManager sharedManager] removeSongAtIndex:indexPath.row];
        [tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
    }
}

@end
