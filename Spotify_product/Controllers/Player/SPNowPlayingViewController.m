//
//  SPNowPlayingViewController.m
//  Spotify_MusicPlayer
//

#import "SPNowPlayingViewController.h"
#import "SPLyricViewController.h"
#import "SPQueueSheetViewController.h"
#import "SPMusicPlayerManager.h"
#import "SPDownloadManager.h"
#import "SPDatabaseManager.h"
#import "SPUserService.h"
#import "SPLyricService.h"
#import "SPConstants.h"
#import "NSString+SPTime.h"
#import "UIImageView+SPCover.h"
#import "SPToastView.h"
#import <Masonry/Masonry.h>

@interface SPNowPlayingViewController ()

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIView *contentView;
@property (nonatomic, strong) UIView *heroGradientHost;
@property (nonatomic, strong) CAGradientLayer *heroGradientLayer;

@property (nonatomic, strong) UILabel *sourceLabel;
@property (nonatomic, strong) UIImageView *coverImageView;
@property (nonatomic, strong) UILabel *songTitleLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) UIButton *favoriteButton;
@property (nonatomic, strong) UIButton *downloadButton;

@property (nonatomic, strong) UISlider *progressSlider;
@property (nonatomic, strong) UILabel *elapsedLabel;
@property (nonatomic, strong) UILabel *durationLabel;

@property (nonatomic, strong) UIButton *shuffleButton;
@property (nonatomic, strong) UIButton *prevButton;
@property (nonatomic, strong) UIButton *playPauseButton;
@property (nonatomic, strong) UIButton *nextButton;
@property (nonatomic, strong) UIButton *repeatButton;
@property (nonatomic, strong) UILabel *audioQualityBadge;

// 歌词预览卡片（5 行展示 + 底部白色胶囊「显示歌词」按钮）
@property (nonatomic, strong) UIView *lyricCardView;
@property (nonatomic, copy) NSArray<UILabel *> *lyricPreviewLabels;
@property (nonatomic, strong, nullable) SPLyricModel *currentLyric;

// 关于艺人卡片
@property (nonatomic, strong) UILabel *aboutArtistNameLabel;
@property (nonatomic, strong) UILabel *aboutArtistDescLabel;

@property (nonatomic, assign) BOOL isFavorite;
@property (nonatomic, assign) BOOL isDraggingSlider;

@end

@implementation SPNowPlayingViewController

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:18.0/255.0 green:18.0/255.0 blue:18.0/255.0 alpha:1.0];
    [self setupUI];
    [self bindNotifications];
    [self syncAllFromPlayer];
    [self fetchLyricForCurrentSong];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.heroGradientLayer.frame = self.heroGradientHost.bounds;
}

#pragma mark - UI

- (void)setupUI {
    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:self.scrollView];
    [self.scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.view);
    }];

    self.contentView = [[UIView alloc] init];
    [self.scrollView addSubview:self.contentView];
    [self.contentView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.scrollView);
        make.width.equalTo(self.scrollView);
    }];

    // 首屏封面主色渐变背景
    self.heroGradientHost = [[UIView alloc] init];
    [self.contentView addSubview:self.heroGradientHost];
    self.heroGradientLayer = [CAGradientLayer layer];
    self.heroGradientLayer.startPoint = CGPointMake(0.5, 0.0);
    self.heroGradientLayer.endPoint = CGPointMake(0.5, 1.0);
    self.heroGradientLayer.locations = @[@0.0, @0.65, @1.0];
    [self.heroGradientHost.layer addSublayer:self.heroGradientLayer];

    // 1. 顶部栏
    UIButton *dismissBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [dismissBtn setImage:[UIImage systemImageNamed:@"chevron.down"] forState:UIControlStateNormal];
    dismissBtn.tintColor = [UIColor whiteColor];
    [dismissBtn addTarget:self action:@selector(handleDismiss) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:dismissBtn];

    self.sourceLabel = [[UILabel alloc] init];
    self.sourceLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    self.sourceLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.9];
    self.sourceLabel.textAlignment = NSTextAlignmentCenter;
    self.sourceLabel.text = @"正在播放";
    [self.contentView addSubview:self.sourceLabel];

    UIButton *moreBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [moreBtn setImage:[UIImage systemImageNamed:@"ellipsis"] forState:UIControlStateNormal];
    moreBtn.tintColor = [UIColor whiteColor];
    [moreBtn addTarget:self action:@selector(handleMoreTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:moreBtn];

    // 2. 专辑封面（UI_SPEC 6.4.2：正方形大封面，居中）
    self.coverImageView = [[UIImageView alloc] init];
    self.coverImageView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.12];
    self.coverImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.coverImageView.clipsToBounds = YES;
    self.coverImageView.layer.cornerRadius = 6.0;
    self.coverImageView.tintColor = [UIColor whiteColor];
    [self.contentView addSubview:self.coverImageView];

    // 3. 歌名 / 艺人 + 收藏 / 下载
    self.songTitleLabel = [[UILabel alloc] init];
    self.songTitleLabel.font = [UIFont systemFontOfSize:22.0 weight:UIFontWeightBold];
    self.songTitleLabel.textColor = [UIColor whiteColor];
    [self.contentView addSubview:self.songTitleLabel];

    self.artistLabel = [[UILabel alloc] init];
    self.artistLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightMedium];
    self.artistLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.78];
    [self.contentView addSubview:self.artistLabel];

    UIImageSymbolConfiguration *actCfg = [UIImageSymbolConfiguration configurationWithPointSize:21.0 weight:UIImageSymbolWeightMedium];
    self.favoriteButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.favoriteButton setImage:[UIImage systemImageNamed:@"plus.circle" withConfiguration:actCfg] forState:UIControlStateNormal];
    self.favoriteButton.tintColor = [UIColor whiteColor];
    [self.favoriteButton addTarget:self action:@selector(handleToggleFavorite) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.favoriteButton];

    self.downloadButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.downloadButton setImage:[UIImage systemImageNamed:@"arrow.down.circle" withConfiguration:actCfg] forState:UIControlStateNormal];
    self.downloadButton.tintColor = [UIColor whiteColor];
    [self.downloadButton addTarget:self action:@selector(handleDownloadTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.downloadButton];

    // 4. 进度条 + 时间
    self.progressSlider = [[UISlider alloc] init];
    self.progressSlider.minimumTrackTintColor = [UIColor whiteColor];
    self.progressSlider.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.25];
    [self.progressSlider setThumbImage:[self thumbImage] forState:UIControlStateNormal];
    [self.progressSlider addTarget:self action:@selector(handleSliderDown) forControlEvents:UIControlEventTouchDown];
    [self.progressSlider addTarget:self action:@selector(handleSliderChanged) forControlEvents:UIControlEventValueChanged];
    [self.progressSlider addTarget:self action:@selector(handleSliderUp) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
    [self.contentView addSubview:self.progressSlider];

    self.elapsedLabel = [[UILabel alloc] init];
    self.elapsedLabel.font = [UIFont monospacedDigitSystemFontOfSize:12.0 weight:UIFontWeightRegular];
    self.elapsedLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.75];
    self.elapsedLabel.text = @"0:00";
    [self.contentView addSubview:self.elapsedLabel];

    self.durationLabel = [[UILabel alloc] init];
    self.durationLabel.font = [UIFont monospacedDigitSystemFontOfSize:12.0 weight:UIFontWeightRegular];
    self.durationLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.75];
    self.durationLabel.textAlignment = NSTextAlignmentRight;
    self.durationLabel.text = @"0:00";
    [self.contentView addSubview:self.durationLabel];

    // 5. 播放控制栏（随机 / 上一首 / 播放暂停 / 下一首 / 循环）
    UIImageSymbolConfiguration *smCfg = [UIImageSymbolConfiguration configurationWithPointSize:20.0 weight:UIImageSymbolWeightMedium];
    UIImageSymbolConfiguration *mdCfg = [UIImageSymbolConfiguration configurationWithPointSize:28.0 weight:UIImageSymbolWeightMedium];

    self.shuffleButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.shuffleButton setImage:[UIImage systemImageNamed:@"shuffle" withConfiguration:smCfg] forState:UIControlStateNormal];
    self.shuffleButton.tintColor = [UIColor whiteColor];
    [self.shuffleButton addTarget:self action:@selector(handleCycleMode) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.shuffleButton];

    self.prevButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.prevButton setImage:[UIImage systemImageNamed:@"backward.end.fill" withConfiguration:mdCfg] forState:UIControlStateNormal];
    self.prevButton.tintColor = [UIColor whiteColor];
    [self.prevButton addTarget:self action:@selector(handlePrev) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.prevButton];

    self.playPauseButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.playPauseButton.backgroundColor = [UIColor whiteColor];
    self.playPauseButton.tintColor = [UIColor blackColor];
    self.playPauseButton.layer.cornerRadius = 32.0;
    [self.playPauseButton addTarget:self action:@selector(handlePlayPause) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.playPauseButton];

    self.nextButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.nextButton setImage:[UIImage systemImageNamed:@"forward.end.fill" withConfiguration:mdCfg] forState:UIControlStateNormal];
    self.nextButton.tintColor = [UIColor whiteColor];
    [self.nextButton addTarget:self action:@selector(handleNext) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.nextButton];

    self.repeatButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.repeatButton setImage:[UIImage systemImageNamed:@"repeat" withConfiguration:smCfg] forState:UIControlStateNormal];
    self.repeatButton.tintColor = [UIColor whiteColor];
    [self.repeatButton addTarget:self action:@selector(handleCycleMode) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.repeatButton];

    // 6. 底部工具行（音质/来源提示 + 播放队列按钮）
    self.audioQualityBadge = [[UILabel alloc] init];
    self.audioQualityBadge.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    self.audioQualityBadge.textColor = SPBrandGreenColor();
    [self.contentView addSubview:self.audioQualityBadge];

    UIButton *queueBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [queueBtn setImage:[UIImage systemImageNamed:@"list.bullet"] forState:UIControlStateNormal];
    queueBtn.tintColor = [UIColor whiteColor];
    [queueBtn addTarget:self action:@selector(handleOpenQueue) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:queueBtn];

    // 7. 歌词预览卡片（对照真机截图：顶部「歌词预览」+ 5 行歌词 + 底部白色胶囊「显示歌词」）
    self.lyricCardView = [[UIView alloc] init];
    self.lyricCardView.layer.cornerRadius = 16.0;
    self.lyricCardView.clipsToBounds = YES;
    [self.contentView addSubview:self.lyricCardView];

    UILabel *lyricHeader = [[UILabel alloc] init];
    lyricHeader.text = @"歌词预览";
    lyricHeader.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightBold];
    lyricHeader.textColor = [UIColor whiteColor];
    [self.lyricCardView addSubview:lyricHeader];

    UIStackView *lyricLinesStack = [[UIStackView alloc] init];
    lyricLinesStack.axis = UILayoutConstraintAxisVertical;
    lyricLinesStack.spacing = 14.0;
    [self.lyricCardView addSubview:lyricLinesStack];

    NSMutableArray<UILabel *> *previewLabels = [NSMutableArray array];
    for (NSInteger i = 0; i < 5; i++) {
        UILabel *lbl = [[UILabel alloc] init];
        lbl.numberOfLines = 2;
        lbl.font = (i == 1)
            ? [UIFont systemFontOfSize:23.0 weight:UIFontWeightBold]
            : [UIFont systemFontOfSize:17.5 weight:UIFontWeightBold];
        lbl.textColor = (i == 1)
            ? [UIColor whiteColor]
            : [UIColor colorWithWhite:1.0 alpha:(i == 4 ? 0.30 : 0.62)];
        [lyricLinesStack addArrangedSubview:lbl];
        [previewLabels addObject:lbl];
    }
    self.lyricPreviewLabels = [previewLabels copy];
    self.lyricPreviewLabels[1].text = @"正在加载歌词...";

    UIButton *expandLyricBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    expandLyricBtn.backgroundColor = [UIColor whiteColor];
    [expandLyricBtn setTitle:@"显示歌词" forState:UIControlStateNormal];
    [expandLyricBtn setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    expandLyricBtn.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightBold];
    expandLyricBtn.layer.cornerRadius = 18.0;
    expandLyricBtn.contentEdgeInsets = UIEdgeInsetsMake(0, 18.0, 0, 18.0);
    [expandLyricBtn addTarget:self action:@selector(handleOpenFullLyrics) forControlEvents:UIControlEventTouchUpInside];
    [self.lyricCardView addSubview:expandLyricBtn];

    UITapGestureRecognizer *lyricTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleOpenFullLyrics)];
    [self.lyricCardView addGestureRecognizer:lyricTap];

    // 8. 关于艺人卡片
    UIView *artistCard = [[UIView alloc] init];
    artistCard.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1.0];
    artistCard.layer.cornerRadius = 14.0;
    [self.contentView addSubview:artistCard];

    UILabel *aboutHeader = [[UILabel alloc] init];
    aboutHeader.text = @"关于艺人";
    aboutHeader.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightBold];
    aboutHeader.textColor = [UIColor whiteColor];
    [artistCard addSubview:aboutHeader];

    self.aboutArtistNameLabel = [[UILabel alloc] init];
    self.aboutArtistNameLabel.font = [UIFont systemFontOfSize:20.0 weight:UIFontWeightBold];
    self.aboutArtistNameLabel.textColor = [UIColor whiteColor];
    [artistCard addSubview:self.aboutArtistNameLabel];

    self.aboutArtistDescLabel = [[UILabel alloc] init];
    self.aboutArtistDescLabel.font = [UIFont systemFontOfSize:14.0];
    self.aboutArtistDescLabel.textColor = [UIColor colorWithWhite:0.75 alpha:1.0];
    self.aboutArtistDescLabel.numberOfLines = 3;
    [artistCard addSubview:self.aboutArtistDescLabel];

    // Constraints
    CGFloat screenH = CGRectGetHeight([UIScreen mainScreen].bounds);
    [self.heroGradientHost mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self.contentView);
        make.height.mas_equalTo(screenH * 0.92);
    }];

    [dismissBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.contentView).offset(56.0);
        make.left.equalTo(self.contentView).offset(16.0);
        make.width.height.mas_equalTo(40.0);
    }];

    [moreBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(dismissBtn);
        make.right.equalTo(self.contentView).offset(-16.0);
        make.width.height.mas_equalTo(40.0);
    }];

    [self.sourceLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(dismissBtn);
        make.left.equalTo(dismissBtn.mas_right).offset(8.0);
        make.right.equalTo(moreBtn.mas_left).offset(-8.0);
    }];

    [self.coverImageView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(dismissBtn.mas_bottom).offset(26.0);
        make.left.equalTo(self.contentView).offset(28.0);
        make.right.equalTo(self.contentView).offset(-28.0);
        make.height.equalTo(self.coverImageView.mas_width);
    }];

    [self.favoriteButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.contentView).offset(-24.0);
        make.top.equalTo(self.coverImageView.mas_bottom).offset(34.0);
        make.width.height.mas_equalTo(36.0);
    }];

    [self.downloadButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.favoriteButton.mas_left).offset(-10.0);
        make.centerY.equalTo(self.favoriteButton);
        make.width.height.mas_equalTo(36.0);
    }];

    [self.songTitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.contentView).offset(24.0);
        make.right.equalTo(self.downloadButton.mas_left).offset(-10.0);
        make.top.equalTo(self.coverImageView.mas_bottom).offset(28.0);
    }];

    [self.artistLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.songTitleLabel);
        make.top.equalTo(self.songTitleLabel.mas_bottom).offset(4.0);
    }];

    [self.progressSlider mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.artistLabel.mas_bottom).offset(24.0);
        make.left.equalTo(self.contentView).offset(24.0);
        make.right.equalTo(self.contentView).offset(-24.0);
    }];

    [self.elapsedLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.progressSlider.mas_bottom).offset(2.0);
        make.left.equalTo(self.progressSlider);
    }];

    [self.durationLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.progressSlider.mas_bottom).offset(2.0);
        make.right.equalTo(self.progressSlider);
    }];

    [self.playPauseButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.elapsedLabel.mas_bottom).offset(18.0);
        make.centerX.equalTo(self.contentView);
        make.width.height.mas_equalTo(64.0);
    }];

    [self.prevButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(self.playPauseButton);
        make.right.equalTo(self.playPauseButton.mas_left).offset(-28.0);
        make.width.height.mas_equalTo(44.0);
    }];

    [self.nextButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(self.playPauseButton);
        make.left.equalTo(self.playPauseButton.mas_right).offset(28.0);
        make.width.height.mas_equalTo(44.0);
    }];

    [self.shuffleButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(self.playPauseButton);
        make.left.equalTo(self.contentView).offset(24.0);
        make.width.height.mas_equalTo(36.0);
    }];

    [self.repeatButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(self.playPauseButton);
        make.right.equalTo(self.contentView).offset(-24.0);
        make.width.height.mas_equalTo(36.0);
    }];

    [self.audioQualityBadge mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.playPauseButton.mas_bottom).offset(22.0);
        make.left.equalTo(self.contentView).offset(24.0);
    }];

    [queueBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(self.audioQualityBadge);
        make.right.equalTo(self.contentView).offset(-22.0);
        make.width.height.mas_equalTo(36.0);
    }];

    [self.lyricCardView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.audioQualityBadge.mas_bottom).offset(28.0);
        make.left.equalTo(self.contentView).offset(16.0);
        make.right.equalTo(self.contentView).offset(-16.0);
    }];

    [lyricHeader mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.lyricCardView).offset(18.0);
        make.left.equalTo(self.lyricCardView).offset(18.0);
    }];

    [lyricLinesStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(lyricHeader.mas_bottom).offset(20.0);
        make.left.equalTo(self.lyricCardView).offset(18.0);
        make.right.equalTo(self.lyricCardView).offset(-18.0);
    }];

    [expandLyricBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(lyricLinesStack.mas_bottom).offset(22.0);
        make.left.equalTo(self.lyricCardView).offset(18.0);
        make.height.mas_equalTo(36.0);
        make.bottom.equalTo(self.lyricCardView).offset(-18.0);
    }];

    [artistCard mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.lyricCardView.mas_bottom).offset(18.0);
        make.left.equalTo(self.contentView).offset(16.0);
        make.right.equalTo(self.contentView).offset(-16.0);
        make.bottom.equalTo(self.contentView).offset(-48.0);
    }];

    [aboutHeader mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(artistCard).offset(16.0);
        make.left.equalTo(artistCard).offset(16.0);
    }];

    [self.aboutArtistNameLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(aboutHeader.mas_bottom).offset(12.0);
        make.left.equalTo(artistCard).offset(16.0);
        make.right.equalTo(artistCard).offset(-16.0);
    }];

    [self.aboutArtistDescLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.aboutArtistNameLabel.mas_bottom).offset(8.0);
        make.left.right.equalTo(self.aboutArtistNameLabel);
        make.bottom.equalTo(artistCard).offset(-18.0);
    }];
}

- (UIImage *)thumbImage {
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(14, 14)];
    return [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [[UIColor whiteColor] setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, 14, 14)] fill];
    }];
}

#pragma mark - Sync & Notifications

- (void)bindNotifications {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(handleSongChanged) name:SPPlayerSongDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(syncStateAndControls) name:SPPlayerStateDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(syncProgress) name:SPPlayerProgressDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(syncMode) name:SPPlayerModeDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(syncDownloadIcon) name:SPDownloadDidUpdateNotification object:nil];
}

- (void)handleSongChanged {
    [self syncAllFromPlayer];
    [self fetchLyricForCurrentSong];
}

- (void)syncAllFromPlayer {
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    SPSongModel *song = pm.currentSong;

    self.songTitleLabel.text = song.title ?: @"未播放歌曲";
    self.artistLabel.text = song.artistName ?: @"Spotify";
    self.sourceLabel.text = song.albumName.length > 0 ? [NSString stringWithFormat:@"播放自「%@」", song.albumName] : @"正在播放";
    self.aboutArtistNameLabel.text = song.artistName ?: @"Spotify 艺人";
    self.aboutArtistDescLabel.text = [NSString stringWithFormat:@"%@ 的精选音乐作品。在 Spotify 探索更多专辑、热门单曲与相似艺人推荐。", song.artistName ?: @"该艺人"];

    if (pm.currentCoverImage) {
        self.coverImageView.image = pm.currentCoverImage;
    } else if (song.coverURL.length > 0) {
        [self.coverImageView sp_setCoverURL:song.coverURL dimension:600 placeholder:[UIImage systemImageNamed:@"music.note"] completion:nil];
    } else {
        self.coverImageView.image = [UIImage systemImageNamed:@"music.note"];
    }

    UIColor *dom = pm.currentDominantColor;
    CGFloat r = 0, g = 0, b = 0, a = 1;
    UIColor *mid = dom;
    if ([dom getRed:&r green:&g blue:&b alpha:&a]) {
        mid = [UIColor colorWithRed:r * 0.55 green:g * 0.55 blue:b * 0.55 alpha:1.0];
    }
    UIColor *baseDark = [UIColor colorWithRed:18.0/255.0 green:18.0/255.0 blue:18.0/255.0 alpha:1.0];
    self.heroGradientLayer.colors = @[(id)dom.CGColor, (id)mid.CGColor, (id)baseDark.CGColor];
    self.lyricCardView.backgroundColor = dom;

    [self syncStateAndControls];
    [self syncProgress];
    [self syncMode];
    [self syncFavoriteState];
    [self syncDownloadIcon];
}

- (void)syncStateAndControls {
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:24.0 weight:UIImageSymbolWeightBold];
    NSString *icon = (pm.state == SPPlayerStatePlaying) ? @"pause.fill" : @"play.fill";
    [self.playPauseButton setImage:[UIImage systemImageNamed:icon withConfiguration:cfg] forState:UIControlStateNormal];
    self.audioQualityBadge.text = [NSString stringWithFormat:@"♫ %@", pm.playbackSourceHint ?: @"iPhone 扬声器"];
}

- (void)syncProgress {
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    if (!self.isDraggingSlider) {
        self.progressSlider.value = pm.progress;
    }
    self.elapsedLabel.text = [NSString sp_formattedTimeFromSeconds:pm.currentTime];
    self.durationLabel.text = [NSString sp_formattedTimeFromSeconds:pm.duration];
    [self updateLyricPreviewForTime:pm.currentTime];
}

- (void)syncMode {
    SPPlayerPlayMode mode = [SPMusicPlayerManager sharedManager].playMode;
    UIImageSymbolConfiguration *smCfg = [UIImageSymbolConfiguration configurationWithPointSize:20.0 weight:UIImageSymbolWeightMedium];
    self.shuffleButton.tintColor = (mode == SPPlayerPlayModeShuffle) ? SPBrandGreenColor() : [UIColor colorWithWhite:1.0 alpha:0.7];
    NSString *repIcon = (mode == SPPlayerPlayModeRepeatOne) ? @"repeat.1" : @"repeat";
    [self.repeatButton setImage:[UIImage systemImageNamed:repIcon withConfiguration:smCfg] forState:UIControlStateNormal];
    self.repeatButton.tintColor = (mode == SPPlayerPlayModeRepeatOne) ? SPBrandGreenColor() : [UIColor colorWithWhite:1.0 alpha:0.7];
}

- (void)syncFavoriteState {
    SPSongModel *song = [SPMusicPlayerManager sharedManager].currentSong;
    if (!song) return;
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    __weak typeof(self) weakSelf = self;
    [[SPDatabaseManager sharedManager] isFavoriteTargetType:SPFavoriteTargetTypeSong targetId:song.songId userId:uid completion:^(BOOL isFav) {
        weakSelf.isFavorite = isFav;
        UIImageSymbolConfiguration *actCfg = [UIImageSymbolConfiguration configurationWithPointSize:21.0 weight:UIImageSymbolWeightMedium];
        NSString *name = isFav ? @"checkmark.circle.fill" : @"plus.circle";
        [weakSelf.favoriteButton setImage:[UIImage systemImageNamed:name withConfiguration:actCfg] forState:UIControlStateNormal];
        weakSelf.favoriteButton.tintColor = isFav ? SPBrandGreenColor() : [UIColor whiteColor];
    }];
}

- (void)syncDownloadIcon {
    SPSongModel *song = [SPMusicPlayerManager sharedManager].currentSong;
    if (!song) return;
    BOOL downloaded = ([[SPDownloadManager sharedManager] localAudioFilePathForSongId:song.songId] != nil);
    UIImageSymbolConfiguration *actCfg = [UIImageSymbolConfiguration configurationWithPointSize:21.0 weight:UIImageSymbolWeightMedium];
    NSString *name = downloaded ? @"arrow.down.circle.fill" : @"arrow.down.circle";
    [self.downloadButton setImage:[UIImage systemImageNamed:name withConfiguration:actCfg] forState:UIControlStateNormal];
    self.downloadButton.tintColor = downloaded ? SPBrandGreenColor() : [UIColor whiteColor];
}

- (void)fetchLyricForCurrentSong {
    SPSongModel *song = [SPMusicPlayerManager sharedManager].currentSong;
    if (!song) return;
    for (NSInteger i = 0; i < (NSInteger)self.lyricPreviewLabels.count; i++) {
        self.lyricPreviewLabels[i].text = (i == 1) ? @"正在加载歌词..." : @"";
        self.lyricPreviewLabels[i].hidden = (i != 1);
    }
    __weak typeof(self) weakSelf = self;
    [[SPLyricService sharedService] fetchLyricForSong:song completion:^(SPLyricModel *lyric) {
        weakSelf.currentLyric = lyric;
        [weakSelf updateLyricPreviewForTime:[SPMusicPlayerManager sharedManager].currentTime];
    }];
}

- (void)updateLyricPreviewForTime:(NSTimeInterval)time {
    if (!self.currentLyric || self.currentLyric.lines.count == 0) {
        for (NSInteger i = 0; i < (NSInteger)self.lyricPreviewLabels.count; i++) {
            self.lyricPreviewLabels[i].text = (i == 1) ? @"暂无同步歌词" : @"";
            self.lyricPreviewLabels[i].hidden = (i != 1);
        }
        return;
    }
    NSInteger total = (NSInteger)self.currentLyric.lines.count;
    NSInteger activeIdx = self.currentLyric.isSynced ? [self.currentLyric lineIndexForTime:time] : 0;
    if (activeIdx == NSNotFound) activeIdx = 0;

    // 5 行窗口：[activeIdx - 1, activeIdx, activeIdx + 1, activeIdx + 2, activeIdx + 3]
    // 只有当前唱到的那一句高亮纯白+大字号，过去的行与后面的行均为原色（半透明淡白）
    NSInteger startIdx = MAX(0, activeIdx - 1);
    for (NSInteger slot = 0; slot < (NSInteger)self.lyricPreviewLabels.count; slot++) {
        UILabel *lbl = self.lyricPreviewLabels[slot];
        NSInteger lineIdx = startIdx + slot;
        if (lineIdx < total) {
            lbl.hidden = NO;
            lbl.text = self.currentLyric.lines[lineIdx].text;
            BOOL isCurrent = (lineIdx == activeIdx);
            lbl.font = isCurrent
                ? [UIFont systemFontOfSize:23.0 weight:UIFontWeightBold]
                : [UIFont systemFontOfSize:17.5 weight:UIFontWeightBold];
            lbl.textColor = isCurrent
                ? [UIColor whiteColor]
                : [UIColor colorWithWhite:1.0 alpha:(slot == 4 ? 0.30 : 0.62)];
        } else {
            lbl.hidden = YES;
            lbl.text = @"";
        }
    }
}

#pragma mark - Actions

- (void)handleDismiss { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)handlePlayPause { [[SPMusicPlayerManager sharedManager] togglePlayPause]; }
- (void)handlePrev { [[SPMusicPlayerManager sharedManager] playPrevious]; }
- (void)handleNext { [[SPMusicPlayerManager sharedManager] playNext]; }
- (void)handleCycleMode { [[SPMusicPlayerManager sharedManager] cyclePlayMode]; }

- (void)handleSliderDown { self.isDraggingSlider = YES; }
- (void)handleSliderChanged {
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    self.elapsedLabel.text = [NSString sp_formattedTimeFromSeconds:self.progressSlider.value * pm.duration];
}
- (void)handleSliderUp {
    self.isDraggingSlider = NO;
    SPMusicPlayerManager *pm = [SPMusicPlayerManager sharedManager];
    [pm seekToTime:self.progressSlider.value * pm.duration];
}

- (void)handleToggleFavorite {
    SPSongModel *song = [SPMusicPlayerManager sharedManager].currentSong;
    if (!song) return;
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    BOOL target = !self.isFavorite;
    [[SPDatabaseManager sharedManager] saveSong:song];
    __weak typeof(self) weakSelf = self;
    [[SPDatabaseManager sharedManager] setFavorite:target targetType:SPFavoriteTargetTypeSong targetId:song.songId userId:uid completion:^(BOOL success) {
        [weakSelf syncFavoriteState];
        [SPToastView showMessage:target ? @"已添加到「我喜欢的歌曲」" : @"已从「我喜欢的歌曲」移除"];
    }];
}

- (void)handleDownloadTapped {
    SPSongModel *song = [SPMusicPlayerManager sharedManager].currentSong;
    if (!song) return;
    [[SPDownloadManager sharedManager] enqueueSong:song];
}

- (void)handleOpenFullLyrics {
    SPLyricViewController *vc = [[SPLyricViewController alloc] initWithLyric:self.currentLyric
                                                             backgroundColor:[SPMusicPlayerManager sharedManager].currentDominantColor];
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)handleOpenQueue {
    SPQueueSheetViewController *vc = [[SPQueueSheetViewController alloc] init];
    if (@available(iOS 15.0, *)) {
        vc.sheetPresentationController.detents = @[UISheetPresentationControllerDetent.mediumDetent, UISheetPresentationControllerDetent.largeDetent];
        vc.sheetPresentationController.prefersGrabberVisible = YES;
    }
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)handleMoreTapped {
    SPSongModel *song = [SPMusicPlayerManager sharedManager].currentSong;
    if (!song) return;
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:song.title message:song.artistName preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"添加到歌单" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [weakSelf presentAddToPlaylistForSong:song];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"查看播放队列" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [weakSelf handleOpenQueue];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"下载离线音频" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [[SPDownloadManager sharedManager] enqueueSong:song];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)presentAddToPlaylistForSong:(SPSongModel *)song {
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    __weak typeof(self) weakSelf = self;
    [[SPDatabaseManager sharedManager] fetchPlaylistsForUserId:uid completion:^(NSArray<SPPlaylistModel *> *playlists) {
        UIAlertController *picker = [UIAlertController alertControllerWithTitle:@"添加到歌单"
                                                                        message:(playlists.count == 0 ? @"你还没有自建歌单，可以先新建一个" : nil)
                                                                 preferredStyle:UIAlertControllerStyleActionSheet];
        for (SPPlaylistModel *pl in playlists) {
            [picker addAction:[UIAlertAction actionWithTitle:pl.name style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
                [[SPDatabaseManager sharedManager] addSong:song toPlaylistId:pl.playlistId completion:^(BOOL success) {
                    [SPToastView showMessage:[NSString stringWithFormat:@"已添加到「%@」", pl.name]];
                }];
            }]];
        }
        [picker addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        [weakSelf presentViewController:picker animated:YES completion:nil];
    }];
}

@end
