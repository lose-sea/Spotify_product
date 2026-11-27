//
//  SPMiniPlayerView.m
//  Spotify_MusicPlayer
//

#import "SPMiniPlayerView.h"
#import "SPConstants.h"
#import "UIImageView+SPCover.h"
#import <Masonry/Masonry.h>

@interface SPMiniPlayerView ()

@property (nonatomic, strong) UIImageView *coverImageView;
@property (nonatomic, strong) UILabel *titleArtistLabel;
@property (nonatomic, strong) UILabel *deviceLabel;
@property (nonatomic, strong) UIButton *deviceButton;
@property (nonatomic, strong) UIButton *addButton;
@property (nonatomic, strong) UIButton *playPauseButton;
@property (nonatomic, strong) UIView *progressTrackView;
@property (nonatomic, strong) UIView *progressFillView;

@property (nonatomic, assign, readwrite) BOOL isPlaying;
@property (nonatomic, assign) CGFloat currentProgress;

@end

@implementation SPMiniPlayerView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    self.backgroundColor = [UIColor colorWithRed:21.0 / 255.0 green:82.0 / 255.0 blue:64.0 / 255.0 alpha:1.0];
    self.layer.cornerRadius = 6.0;
    self.clipsToBounds = YES;

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleCardTapped)];
    [self addGestureRecognizer:tap];

    self.coverImageView = [[UIImageView alloc] init];
    self.coverImageView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.18];
    self.coverImageView.layer.cornerRadius = SPCardCornerRadius;
    self.coverImageView.clipsToBounds = YES;
    self.coverImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.coverImageView.tintColor = [UIColor whiteColor];
    self.coverImageView.image = [UIImage systemImageNamed:@"music.note"];
    [self addSubview:self.coverImageView];

    self.titleArtistLabel = [[UILabel alloc] init];
    self.titleArtistLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
    self.titleArtistLabel.textColor = [UIColor whiteColor];
    self.titleArtistLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self addSubview:self.titleArtistLabel];

    self.deviceLabel = [[UILabel alloc] init];
    self.deviceLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    self.deviceLabel.textColor = SPBrandGreenColor();
    self.deviceLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self addSubview:self.deviceLabel];

    UIImageSymbolConfiguration *iconConfig = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightMedium];

    self.deviceButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.deviceButton setImage:[UIImage systemImageNamed:@"headphones" withConfiguration:iconConfig] forState:UIControlStateNormal];
    self.deviceButton.tintColor = SPBrandGreenColor();
    self.deviceButton.userInteractionEnabled = NO;
    [self addSubview:self.deviceButton];

    self.addButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.addButton setImage:[UIImage systemImageNamed:@"plus.circle" withConfiguration:iconConfig] forState:UIControlStateNormal];
    self.addButton.tintColor = [UIColor whiteColor];
    [self.addButton addTarget:self action:@selector(handleAddTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.addButton];

    self.playPauseButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.playPauseButton setImage:[UIImage systemImageNamed:@"play.fill" withConfiguration:iconConfig] forState:UIControlStateNormal];
    self.playPauseButton.tintColor = [UIColor whiteColor];
    [self.playPauseButton addTarget:self action:@selector(handlePlayPauseTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.playPauseButton];

    self.progressTrackView = [[UIView alloc] init];
    self.progressTrackView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.25];
    self.progressTrackView.layer.cornerRadius = 1.0;
    [self addSubview:self.progressTrackView];

    self.progressFillView = [[UIView alloc] init];
    self.progressFillView.backgroundColor = [UIColor whiteColor];
    self.progressFillView.layer.cornerRadius = 1.0;
    [self.progressTrackView addSubview:self.progressFillView];

    [self.coverImageView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(8.0);
        make.centerY.equalTo(self).offset(-1.0);
        make.width.height.mas_equalTo(40.0);
    }];

    [self.playPauseButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-6.0);
        make.centerY.equalTo(self.coverImageView);
        make.width.height.mas_equalTo(36.0);
    }];

    [self.addButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.playPauseButton.mas_left).offset(-4.0);
        make.centerY.equalTo(self.coverImageView);
        make.width.height.mas_equalTo(36.0);
    }];

    [self.deviceButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.addButton.mas_left).offset(-4.0);
        make.centerY.equalTo(self.coverImageView);
        make.width.height.mas_equalTo(32.0);
    }];

    [self.titleArtistLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.coverImageView.mas_right).offset(10.0);
        make.right.equalTo(self.deviceButton.mas_left).offset(-6.0);
        make.top.equalTo(self.coverImageView).offset(2.0);
    }];

    [self.deviceLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.titleArtistLabel);
        make.top.equalTo(self.titleArtistLabel.mas_bottom).offset(2.0);
    }];

    [self.progressTrackView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(8.0);
        make.right.equalTo(self).offset(-8.0);
        make.bottom.equalTo(self);
        make.height.mas_equalTo(2.0);
    }];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self updateProgressFillFrame];
}

- (void)configureWithTitle:(NSString *)title
                    artist:(NSString *)artist
                deviceText:(NSString *)deviceText
           accentBackColor:(nullable UIColor *)accentColor {
    [self configureWithTitle:title artist:artist deviceText:deviceText coverURL:nil coverImage:nil accentBackColor:accentColor isFavorite:NO];
}

- (void)configureWithTitle:(NSString *)title
                    artist:(NSString *)artist
                deviceText:(NSString *)deviceText
                  coverURL:(nullable NSString *)coverURL
                coverImage:(nullable UIImage *)coverImage
           accentBackColor:(nullable UIColor *)accentColor
                isFavorite:(BOOL)isFavorite {
    self.titleArtistLabel.text = [NSString stringWithFormat:@"%@・%@", title ?: @"", artist ?: @""];
    self.deviceLabel.text = deviceText ?: @"iPhone 扬声器";

    if (coverImage) {
        self.coverImageView.contentMode = UIViewContentModeScaleAspectFill;
        self.coverImageView.image = coverImage;
    } else if (coverURL.length > 0) {
        self.coverImageView.contentMode = UIViewContentModeScaleAspectFill;
        [self.coverImageView sp_setCoverURL:coverURL dimension:300 placeholder:[UIImage systemImageNamed:@"music.note"] completion:nil];
    } else {
        self.coverImageView.contentMode = UIViewContentModeCenter;
        self.coverImageView.image = [UIImage systemImageNamed:@"music.note"];
    }

    if (accentColor) {
        CGFloat r = 0, g = 0, b = 0, a = 1;
        if ([accentColor getRed:&r green:&g blue:&b alpha:&a]) {
            UIColor *darkened = [UIColor colorWithRed:r * 0.58 green:g * 0.58 blue:b * 0.58 alpha:1.0];
            [UIView animateWithDuration:0.25 animations:^{
                self.backgroundColor = darkened;
            }];
        } else {
            self.backgroundColor = accentColor;
        }
    }
    [self setFavorite:isFavorite];
}

- (void)setFavorite:(BOOL)favorite {
    UIImageSymbolConfiguration *iconConfig = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightMedium];
    NSString *name = favorite ? @"checkmark.circle.fill" : @"plus.circle";
    [self.addButton setImage:[UIImage systemImageNamed:name withConfiguration:iconConfig] forState:UIControlStateNormal];
    self.addButton.tintColor = favorite ? SPBrandGreenColor() : [UIColor whiteColor];
}

- (void)updateProgress:(CGFloat)progress {
    self.currentProgress = MAX(0.0, MIN(1.0, progress));
    [self updateProgressFillFrame];
}

- (void)setPlaying:(BOOL)playing {
    self.isPlaying = playing;
    UIImageSymbolConfiguration *iconConfig = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightMedium];
    NSString *iconName = playing ? @"pause.fill" : @"play.fill";
    [self.playPauseButton setImage:[UIImage systemImageNamed:iconName withConfiguration:iconConfig] forState:UIControlStateNormal];
}

- (void)updateProgressFillFrame {
    CGFloat trackWidth = CGRectGetWidth(self.progressTrackView.bounds);
    CGFloat trackHeight = CGRectGetHeight(self.progressTrackView.bounds);
    self.progressFillView.frame = CGRectMake(0, 0, trackWidth * self.currentProgress, trackHeight);
}

- (void)handleCardTapped {
    if (self.onTapExpand) self.onTapExpand();
}

- (void)handlePlayPauseTapped {
    if (self.onTapPlayPause) {
        self.onTapPlayPause(!self.isPlaying);
    } else {
        [self setPlaying:!self.isPlaying];
    }
}

- (void)handleAddTapped {
    if (self.onTapAdd) self.onTapAdd();
}

@end
