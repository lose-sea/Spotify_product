//
//  SPLyricViewController.m
//  Spotify_MusicPlayer
//

#import "SPLyricViewController.h"
#import "SPMusicPlayerManager.h"
#import "SPLyricService.h"
#import "SPConstants.h"
#import "NSString+SPTime.h"
#import <Masonry/Masonry.h>

@interface SPLyricLineCell : UITableViewCell
@property (nonatomic, strong) UILabel *lyricLabel;
@end

@implementation SPLyricLineCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.lyricLabel = [[UILabel alloc] init];
        self.lyricLabel.font = [UIFont systemFontOfSize:24.0 weight:UIFontWeightBold];
        self.lyricLabel.numberOfLines = 0;
        [self.contentView addSubview:self.lyricLabel];
        [self.lyricLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(self.contentView).insets(UIEdgeInsetsMake(10.0, 24.0, 10.0, 24.0));
        }];
    }
    return self;
}
@end

@interface SPLyricViewController () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong, nullable) SPLyricModel *lyricModel;
@property (nonatomic, strong) UIColor *themeColor;
@property (nonatomic, assign) NSInteger activeLineIndex;

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) UISlider *progressSlider;
@property (nonatomic, strong) UILabel *currentTimeLabel;
@property (nonatomic, strong) UILabel *remainingTimeLabel;
@property (nonatomic, strong) UIButton *playPauseButton;
@property (nonatomic, assign) BOOL isDraggingSlider;

@end

@implementation SPLyricViewController

- (instancetype)initWithLyric:(nullable SPLyricModel *)lyric backgroundColor:(UIColor *)bgColor {
    self = [super init];
    if (self) {
        _lyricModel = lyric;
        _themeColor = bgColor ?: [UIColor colorWithRed:167.0/255.0 green:92.0/255.0 blue:40.0/255.0 alpha:1.0];
        _activeLineIndex = NSNotFound;
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = self.themeColor;
    [self setupUI];
    [self bindNotifications];
    [self syncFromPlayer];
    if (!self.lyricModel) {
        [self loadCurrentSongLyric];
    }
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (void)setupUI {
    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [closeBtn setImage:[UIImage systemImageNamed:@"chevron.down"] forState:UIControlStateNormal];
    closeBtn.tintColor = [UIColor whiteColor];
    [closeBtn addTarget:self action:@selector(handleClose) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:closeBtn];

    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightBold];
    self.titleLabel.textColor = [UIColor whiteColor];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.titleLabel];

    self.artistLabel = [[UILabel alloc] init];
    self.artistLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    self.artistLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.8];
    self.artistLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.artistLabel];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = [UIColor clearColor];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.showsVerticalScrollIndicator = NO;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.estimatedRowHeight = 56.0;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.contentInset = UIEdgeInsetsMake(24.0, 0, 120.0, 0);
    [self.tableView registerClass:[SPLyricLineCell class] forCellReuseIdentifier:@"LyricCell"];
    [self.view addSubview:self.tableView];

    self.emptyLabel = [[UILabel alloc] init];
    self.emptyLabel.text = @"暂无歌词\n请静静欣赏这段旋律";
    self.emptyLabel.font = [UIFont systemFontOfSize:18.0 weight:UIFontWeightSemibold];
    self.emptyLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.85];
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.numberOfLines = 2;
    self.emptyLabel.hidden = YES;
    [self.view addSubview:self.emptyLabel];

    UIView *bottomBar = [[UIView alloc] init];
    [self.view addSubview:bottomBar];

    self.progressSlider = [[UISlider alloc] init];
    self.progressSlider.minimumTrackTintColor = [UIColor whiteColor];
    self.progressSlider.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.28];
    [self.progressSlider setThumbImage:[self smallThumbImage] forState:UIControlStateNormal];
    [self.progressSlider addTarget:self action:@selector(handleSliderDown) forControlEvents:UIControlEventTouchDown];
    [self.progressSlider addTarget:self action:@selector(handleSliderUp) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
    [bottomBar addSubview:self.progressSlider];

    self.currentTimeLabel = [[UILabel alloc] init];
    self.currentTimeLabel.font = [UIFont monospacedDigitSystemFontOfSize:12.0 weight:UIFontWeightMedium];
    self.currentTimeLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.85];
    [bottomBar addSubview:self.currentTimeLabel];

    self.remainingTimeLabel = [[UILabel alloc] init];
    self.remainingTimeLabel.font = [UIFont monospacedDigitSystemFontOfSize:12.0 weight:UIFontWeightMedium];
    self.remainingTimeLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.85];
    self.remainingTimeLabel.textAlignment = NSTextAlignmentRight;
    [bottomBar addSubview:self.remainingTimeLabel];

    self.playPauseButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.playPauseButton.backgroundColor = [UIColor whiteColor];
    self.playPauseButton.tintColor = [UIColor blackColor];
    self.playPauseButton.layer.cornerRadius = 28.0;
    [self.playPauseButton addTarget:self action:@selector(handlePlayPause) forControlEvents:UIControlEventTouchUpInside];
    [bottomBar addSubview:self.playPauseButton];

    [closeBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(10.0);
        make.left.equalTo(self.view).offset(14.0);
        make.width.height.mas_equalTo(40.0);
    }];

    [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(12.0);
        make.left.equalTo(closeBtn.mas_right).offset(8.0);
        make.right.equalTo(self.view).offset(-62.0);
    }];

    [self.artistLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.titleLabel.mas_bottom).offset(2.0);
        make.left.right.equalTo(self.titleLabel);
    }];

    [bottomBar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom).offset(-12.0);
        make.height.mas_equalTo(112.0);
    }];

    [self.progressSlider mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(bottomBar).offset(6.0);
        make.left.equalTo(bottomBar).offset(24.0);
        make.right.equalTo(bottomBar).offset(-24.0);
    }];

    [self.currentTimeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.progressSlider.mas_bottom).offset(2.0);
        make.left.equalTo(self.progressSlider);
    }];

    [self.remainingTimeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.progressSlider.mas_bottom).offset(2.0);
        make.right.equalTo(self.progressSlider);
    }];

    [self.playPauseButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(bottomBar);
        make.bottom.equalTo(bottomBar).offset(-4.0);
        make.width.height.mas_equalTo(56.0);
    }];

    [self.tableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.artistLabel.mas_bottom).offset(12.0);
        make.left.right.equalTo(self.view);
        make.bottom.equalTo(bottomBar.mas_top);
    }];

    [self.emptyLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(self.tableView);
    }];
}

- (UIImage *)smallThumbImage {
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(12, 12)];
    return [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [[UIColor whiteColor] setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, 12, 12)] fill];
    }];
}

- (void)bindNotifications {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(handleSongChanged) name:SPPlayerSongDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(syncFromPlayer) name:SPPlayerStateDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(handleProgressChanged) name:SPPlayerProgressDidChangeNotification object:nil];
}

- (void)handleSongChanged {
    self.view.backgroundColor = [SPMusicPlayerManager sharedManager].currentDominantColor;
    [self syncFromPlayer];
    [self loadCurrentSongLyric];
}

- (void)loadCurrentSongLyric {
    SPSongModel *song = [SPMusicPlayerManager sharedManager].currentSong;
    if (!song) return;
    __weak typeof(self) weakSelf = self;
    [[SPLyricService sharedService] fetchLyricForSong:song completion:^(SPLyricModel *lyric) {
        weakSelf.lyricModel = lyric;
        weakSelf.activeLineIndex = NSNotFound;
        weakSelf.emptyLabel.hidden = (lyric.lines.count > 0);
        [weakSelf.tableView reloadData];
        [weakSelf handleProgressChanged];
    }];
}

- (void)syncFromPlayer {
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    self.titleLabel.text = pm.currentSong.title ?: @"";
    self.artistLabel.text = pm.currentSong.artistName ?: @"";
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:22.0 weight:UIImageSymbolWeightBold];
    NSString *icon = (pm.state == SPPlayerStatePlaying) ? @"pause.fill" : @"play.fill";
    [self.playPauseButton setImage:[UIImage systemImageNamed:icon withConfiguration:cfg] forState:UIControlStateNormal];
    self.emptyLabel.hidden = (self.lyricModel.lines.count > 0);
    [self handleProgressChanged];
}

- (void)handleProgressChanged {
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    if (!self.isDraggingSlider) {
        self.progressSlider.value = pm.progress;
    }
    self.currentTimeLabel.text = [NSString sp_formattedTimeFromSeconds:pm.currentTime];
    self.remainingTimeLabel.text = [NSString sp_formattedRemainingTimeFromSeconds:(pm.duration - pm.currentTime)];

    if (self.lyricModel.isSynced && self.lyricModel.lines.count > 0) {
        NSInteger idx = [self.lyricModel lineIndexForTime:pm.currentTime];
        if (idx != NSNotFound && idx != self.activeLineIndex) {
            self.activeLineIndex = idx;
            [self.tableView reloadData];
            NSIndexPath *ip = [NSIndexPath indexPathForRow:idx inSection:0];
            [self.tableView scrollToRowAtIndexPath:ip atScrollPosition:UITableViewScrollPositionMiddle animated:YES];
        }
    }
}

#pragma mark - UITableViewDataSource & Delegate

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.lyricModel.lines.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SPLyricLineCell *cell = [tableView dequeueReusableCellWithIdentifier:@"LyricCell" forIndexPath:indexPath];
    SPLyricLine *line = self.lyricModel.lines[indexPath.row];
    cell.lyricLabel.text = line.text;
    if (!self.lyricModel.isSynced) {
        cell.lyricLabel.textColor = [UIColor whiteColor];
        cell.lyricLabel.font = [UIFont systemFontOfSize:22.0 weight:UIFontWeightBold];
    } else if (self.activeLineIndex != NSNotFound && indexPath.row == self.activeLineIndex) {
        // 只渲染当前唱到的这一句，过去的行与未唱的行统一恢复原色
        cell.lyricLabel.textColor = [UIColor whiteColor];
        cell.lyricLabel.font = [UIFont systemFontOfSize:26.0 weight:UIFontWeightBold];
    } else {
        cell.lyricLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
        cell.lyricLabel.font = [UIFont systemFontOfSize:21.0 weight:UIFontWeightBold];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.lyricModel.isSynced) return;
    SPLyricLine *line = self.lyricModel.lines[indexPath.row];
    [[SPMusicPlayerManager sharedManager] seekToTime:line.time];
}

#pragma mark - Actions

- (void)handleClose {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)handlePlayPause {
    [[SPMusicPlayerManager sharedManager] togglePlayPause];
}

- (void)handleSliderDown {
    self.isDraggingSlider = YES;
}

- (void)handleSliderUp {
    self.isDraggingSlider = NO;
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    [pm seekToTime:self.progressSlider.value * pm.duration];
}

@end
