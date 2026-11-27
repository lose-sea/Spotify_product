//
//  SPHomeCells.m
//  Spotify_MusicPlayer
//

#import "SPHomeCells.h"
#import "SPConstants.h"
#import "UIImageView+SPCover.h"
#import <Masonry/Masonry.h>

#pragma mark - 内部通用渐变封面视图（支持真实在线封面 SDWebImage + 渐变兜底）

@interface SPArtworkPlaceholderView : UIView

@property (nonatomic, strong) CAGradientLayer *gradientLayer;
@property (nonatomic, strong) UIImageView *symbolView;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UIImageView *remoteImageView;

- (void)configurePrimary:(UIColor *)primary
               secondary:(UIColor *)secondary
                  symbol:(NSString *)symbolName
                   badge:(nullable NSString *)badge
                coverURL:(nullable NSString *)coverURL
                 isSmall:(BOOL)isSmall;

@end

@implementation SPArtworkPlaceholderView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.clipsToBounds = YES;
        self.gradientLayer = [CAGradientLayer layer];
        self.gradientLayer.startPoint = CGPointMake(0, 0);
        self.gradientLayer.endPoint = CGPointMake(1, 1);
        [self.layer addSublayer:self.gradientLayer];

        self.symbolView = [[UIImageView alloc] init];
        self.symbolView.tintColor = [UIColor colorWithWhite:1.0 alpha:0.28];
        self.symbolView.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:self.symbolView];

        self.badgeLabel = [[UILabel alloc] init];
        self.badgeLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
        self.badgeLabel.textAlignment = NSTextAlignmentCenter;
        [self addSubview:self.badgeLabel];

        self.remoteImageView = [[UIImageView alloc] init];
        self.remoteImageView.contentMode = UIViewContentModeScaleAspectFill;
        self.remoteImageView.clipsToBounds = YES;
        self.remoteImageView.hidden = YES;
        [self addSubview:self.remoteImageView];

        [self.symbolView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.center.equalTo(self);
            make.width.height.equalTo(self).multipliedBy(0.42);
        }];

        [self.badgeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.center.equalTo(self);
            make.left.equalTo(self).offset(8.0);
            make.right.equalTo(self).offset(-8.0);
        }];

        [self.remoteImageView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(self);
        }];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.gradientLayer.frame = self.bounds;
}

- (void)configurePrimary:(UIColor *)primary
               secondary:(UIColor *)secondary
                  symbol:(NSString *)symbolName
                   badge:(NSString *)badge
                coverURL:(nullable NSString *)coverURL
                 isSmall:(BOOL)isSmall {
    UIColor *p = primary ?: [UIColor colorWithRed:40.0/255.0 green:50.0/255.0 blue:60.0/255.0 alpha:1.0];
    UIColor *s = secondary ?: [UIColor colorWithRed:20.0/255.0 green:25.0/255.0 blue:30.0/255.0 alpha:1.0];
    self.gradientLayer.colors = @[
        (id)p.CGColor,
        (id)s.CGColor
    ];
    self.symbolView.image = [UIImage systemImageNamed:symbolName ?: @"music.note"];
    if (badge.length > 0) {
        self.badgeLabel.hidden = NO;
        self.badgeLabel.text = badge;
        self.badgeLabel.font = [UIFont systemFontOfSize:(isSmall ? 16.0 : 26.0) weight:UIFontWeightHeavy];
        self.symbolView.alpha = 0.25;
    } else {
        self.badgeLabel.hidden = YES;
        self.symbolView.alpha = 0.9;
        self.symbolView.tintColor = [UIColor whiteColor];
    }
    if (coverURL.length > 0) {
        self.remoteImageView.hidden = NO;
        [self.remoteImageView sp_setCoverURL:coverURL dimension:300 placeholder:nil completion:nil];
    } else {
        self.remoteImageView.hidden = YES;
        self.remoteImageView.image = nil;
    }
}

@end

#pragma mark - 1. SPHomeShortcutCell（2 列快速访问卡片）

@interface SPHomeShortcutCell ()

@property (nonatomic, strong) SPArtworkPlaceholderView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;

@end

@implementation SPHomeShortcutCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        // 对照截图 f92e/5293：圆角 4pt 的深灰底卡片（浅色模式自动适配 secondarySystemBackgroundColor）
        self.contentView.backgroundColor = [UIColor secondarySystemBackgroundColor];
        self.contentView.layer.cornerRadius = SPCardCornerRadius;
        self.contentView.clipsToBounds = YES;

        self.coverView = [[SPArtworkPlaceholderView alloc] init];
        [self.contentView addSubview:self.coverView];

        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightBold];
        self.titleLabel.textColor = [UIColor labelColor];
        self.titleLabel.numberOfLines = 2;
        self.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [self.contentView addSubview:self.titleLabel];

        [self.coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.top.bottom.equalTo(self.contentView);
            make.width.equalTo(self.contentView.mas_height);
        }];

        [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.coverView.mas_right).offset(10.0);
            make.right.equalTo(self.contentView).offset(-8.0);
            make.centerY.equalTo(self.contentView);
        }];
    }
    return self;
}

- (void)configureWithItem:(SPHomeItem *)item {
    [self.coverView configurePrimary:item.primaryColor
                           secondary:item.secondaryColor
                              symbol:item.symbolName
                               badge:item.badgeLetter
                            coverURL:item.coverURL
                             isSmall:YES];
    self.titleLabel.text = item.title;
}

@end

#pragma mark - 2. SPHomeMediaCardCell（今日推荐 / 收录专辑 / 最近播放）

@interface SPHomeMediaCardCell ()

@property (nonatomic, strong) SPArtworkPlaceholderView *coverView;
@property (nonatomic, strong) UILabel *tagLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIStackView *textStack;

@end

@implementation SPHomeMediaCardCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.coverView = [[SPArtworkPlaceholderView alloc] init];
        self.coverView.layer.cornerRadius = 6.0;
        [self.contentView addSubview:self.coverView];

        self.tagLabel = [[UILabel alloc] init];
        self.tagLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
        self.tagLabel.textColor = [UIColor secondaryLabelColor];

        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightSemibold];
        self.titleLabel.textColor = [UIColor labelColor];
        self.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;

        self.subtitleLabel = [[UILabel alloc] init];
        self.subtitleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightRegular];
        self.subtitleLabel.textColor = [UIColor secondaryLabelColor];
        self.subtitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;

        self.textStack = [[UIStackView alloc] initWithArrangedSubviews:@[self.tagLabel, self.titleLabel, self.subtitleLabel]];
        self.textStack.axis = UILayoutConstraintAxisVertical;
        self.textStack.spacing = 2.0;
        [self.contentView addSubview:self.textStack];

        [self.coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.right.equalTo(self.contentView);
            make.height.equalTo(self.coverView.mas_width);
        }];

        [self.textStack mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.coverView.mas_bottom).offset(8.0);
            make.left.right.equalTo(self.contentView);
        }];
    }
    return self;
}

- (void)configureWithItem:(SPHomeItem *)item showTag:(BOOL)showTag compact:(BOOL)compact {
    [self.coverView configurePrimary:item.primaryColor
                           secondary:item.secondaryColor
                              symbol:item.symbolName
                               badge:item.badgeLetter
                            coverURL:item.coverURL
                             isSmall:compact];
    self.tagLabel.hidden = !(showTag && item.tagText.length > 0);
    self.tagLabel.text = item.tagText;
    self.titleLabel.text = item.title;
    self.titleLabel.font = [UIFont systemFontOfSize:(compact ? 13.0 : 14.0) weight:UIFontWeightSemibold];
    self.subtitleLabel.text = item.subtitle;
    self.subtitleLabel.hidden = (item.subtitle.length == 0);
}

@end

#pragma mark - 3. SPHomeRadioCardCell（Spotify 标志性彩色电台卡，对照截图 f92e）

@interface SPHomeRadioCardCell ()

@property (nonatomic, strong) UIView *cardContainer;
@property (nonatomic, strong) UIImageView *miniLogoView;
@property (nonatomic, strong) UILabel *radioCornerLabel;
@property (nonatomic, strong) UIImageView *centerAvatarImageView;
@property (nonatomic, strong) UIImageView *leftSmallImageView;
@property (nonatomic, strong) UIImageView *rightSmallImageView;
@property (nonatomic, strong) UILabel *artistOverlayLabel;
@property (nonatomic, strong) UILabel *descLabel;

@end

@implementation SPHomeRadioCardCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.cardContainer = [[UIView alloc] init];
        self.cardContainer.layer.cornerRadius = 6.0;
        self.cardContainer.clipsToBounds = YES;
        [self.contentView addSubview:self.cardContainer];

        UIImage *logo = [[UIImage imageNamed:@"SpotifyMark"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        self.miniLogoView = [[UIImageView alloc] initWithImage:logo];
        self.miniLogoView.tintColor = [UIColor blackColor];
        [self.cardContainer addSubview:self.miniLogoView];

        self.radioCornerLabel = [[UILabel alloc] init];
        self.radioCornerLabel.text = @"电台";
        self.radioCornerLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
        self.radioCornerLabel.textColor = [UIColor blackColor];
        [self.cardContainer addSubview:self.radioCornerLabel];

        // 严格对照截图 f92e：三连真实圆形艺人头像（SDWebImage 加载）
        self.leftSmallImageView = [[UIImageView alloc] init];
        self.leftSmallImageView.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.2];
        self.leftSmallImageView.contentMode = UIViewContentModeScaleAspectFill;
        self.leftSmallImageView.layer.cornerRadius = 24.0;
        self.leftSmallImageView.clipsToBounds = YES;
        [self.cardContainer addSubview:self.leftSmallImageView];

        self.rightSmallImageView = [[UIImageView alloc] init];
        self.rightSmallImageView.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.2];
        self.rightSmallImageView.contentMode = UIViewContentModeScaleAspectFill;
        self.rightSmallImageView.layer.cornerRadius = 24.0;
        self.rightSmallImageView.clipsToBounds = YES;
        [self.cardContainer addSubview:self.rightSmallImageView];

        self.centerAvatarImageView = [[UIImageView alloc] init];
        self.centerAvatarImageView.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.85];
        self.centerAvatarImageView.contentMode = UIViewContentModeScaleAspectFill;
        self.centerAvatarImageView.layer.cornerRadius = 38.0;
        self.centerAvatarImageView.clipsToBounds = YES;
        [self.cardContainer addSubview:self.centerAvatarImageView];

        self.artistOverlayLabel = [[UILabel alloc] init];
        self.artistOverlayLabel.font = [UIFont systemFontOfSize:19.0 weight:UIFontWeightHeavy];
        self.artistOverlayLabel.textColor = [UIColor blackColor];
        [self.cardContainer addSubview:self.artistOverlayLabel];

        self.descLabel = [[UILabel alloc] init];
        self.descLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightRegular];
        self.descLabel.textColor = [UIColor secondaryLabelColor];
        self.descLabel.numberOfLines = 2;
        [self.contentView addSubview:self.descLabel];

        [self.cardContainer mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.right.equalTo(self.contentView);
            make.height.equalTo(self.cardContainer.mas_width);
        }];

        [self.miniLogoView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.equalTo(self.cardContainer).offset(8.0);
            make.width.height.mas_equalTo(15.0);
        }];

        [self.radioCornerLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.cardContainer).offset(8.0);
            make.right.equalTo(self.cardContainer).offset(-8.0);
        }];

        [self.centerAvatarImageView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.centerX.equalTo(self.cardContainer);
            make.centerY.equalTo(self.cardContainer).offset(-6.0);
            make.width.height.mas_equalTo(76.0);
        }];

        [self.leftSmallImageView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.centerY.equalTo(self.centerAvatarImageView);
            make.right.equalTo(self.centerAvatarImageView.mas_left).offset(12.0);
            make.width.height.mas_equalTo(48.0);
        }];

        [self.rightSmallImageView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.centerY.equalTo(self.centerAvatarImageView);
            make.left.equalTo(self.centerAvatarImageView.mas_right).offset(-12.0);
            make.width.height.mas_equalTo(48.0);
        }];

        [self.artistOverlayLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.cardContainer).offset(10.0);
            make.right.equalTo(self.cardContainer).offset(-10.0);
            make.bottom.equalTo(self.cardContainer).offset(-8.0);
        }];

        [self.descLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.cardContainer.mas_bottom).offset(8.0);
            make.left.right.equalTo(self.contentView);
        }];
    }
    return self;
}

- (void)configureWithItem:(SPHomeItem *)item {
    self.cardContainer.backgroundColor = item.primaryColor;
    self.artistOverlayLabel.text = item.title;
    self.descLabel.text = item.subtitle;
    [self.centerAvatarImageView sp_setCoverURL:item.coverURL dimension:300 placeholder:nil completion:nil];
    NSString *leftURL = item.extraCoverURLs.count > 0 ? item.extraCoverURLs[0] : item.coverURL;
    NSString *rightURL = item.extraCoverURLs.count > 1 ? item.extraCoverURLs[1] : item.coverURL;
    [self.leftSmallImageView sp_setCoverURL:leftURL dimension:300 placeholder:nil completion:nil];
    [self.rightSmallImageView sp_setCoverURL:rightURL dimension:300 placeholder:nil completion:nil];
}

@end

#pragma mark - 4. SPHomeArtistCircleCell（你最爱的艺人正圆头像，对照截图 043d）

@interface SPHomeArtistCircleCell ()

@property (nonatomic, strong) SPArtworkPlaceholderView *avatarView;
@property (nonatomic, strong) UILabel *nameLabel;

@end

@implementation SPHomeArtistCircleCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.avatarView = [[SPArtworkPlaceholderView alloc] init];
        [self.contentView addSubview:self.avatarView];

        self.nameLabel = [[UILabel alloc] init];
        self.nameLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightSemibold];
        self.nameLabel.textColor = [UIColor labelColor];
        self.nameLabel.textAlignment = NSTextAlignmentCenter;
        [self.contentView addSubview:self.nameLabel];

        [self.avatarView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.right.equalTo(self.contentView);
            make.height.equalTo(self.avatarView.mas_width);
        }];

        [self.nameLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.avatarView.mas_bottom).offset(10.0);
            make.left.right.equalTo(self.contentView);
        }];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.avatarView.layer.cornerRadius = CGRectGetWidth(self.avatarView.bounds) * 0.5;
}

- (void)configureWithItem:(SPHomeItem *)item {
    [self.avatarView configurePrimary:item.primaryColor
                            secondary:item.secondaryColor
                               symbol:item.symbolName
                                badge:item.badgeLetter
                             coverURL:item.coverURL
                              isSmall:NO];
    self.nameLabel.text = item.title;
}

@end

#pragma mark - 4.5 SPHomeReleaseCardCell（「关注中」最新发布大卡片，严格对齐用户截图）

@interface SPHomeReleaseCardCell ()

@property (nonatomic, strong) SPArtworkPlaceholderView *coverView;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) UILabel *releaseMetaLabel;
@property (nonatomic, strong) UIButton *moreButton;
@property (nonatomic, strong) UILabel *trackInfoLabel;
@property (nonatomic, strong) UIButton *previewPillButton;
@property (nonatomic, strong) UIButton *addButton;
@property (nonatomic, strong) UIButton *playButton;

@end

@implementation SPHomeReleaseCardCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        // 大圆角彩色卡片底（具体颜色按专辑封面主色动态设置）
        self.contentView.layer.cornerRadius = 12.0;
        self.contentView.clipsToBounds = YES;

        // 1. 左侧 84x84 圆角专辑封面
        self.coverView = [[SPArtworkPlaceholderView alloc] init];
        self.coverView.layer.cornerRadius = 6.0;
        [self.contentView addSubview:self.coverView];

        // 2. 右侧歌手名 + 专辑/发布时间
        self.artistLabel = [[UILabel alloc] init];
        self.artistLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightBold];
        self.artistLabel.textColor = [UIColor whiteColor];
        [self.contentView addSubview:self.artistLabel];

        self.releaseMetaLabel = [[UILabel alloc] init];
        self.releaseMetaLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightRegular];
        self.releaseMetaLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.75];
        [self.contentView addSubview:self.releaseMetaLabel];

        self.moreButton = [UIButton buttonWithType:UIButtonTypeSystem];
        [self.moreButton setImage:[UIImage systemImageNamed:@"ellipsis"] forState:UIControlStateNormal];
        self.moreButton.tintColor = [UIColor colorWithWhite:1.0 alpha:0.8];
        self.moreButton.transform = CGAffineTransformMakeRotation(M_PI_2);
        [self.contentView addSubview:self.moreButton];

        // 3. 中间行：1首歌曲・xxx
        self.trackInfoLabel = [[UILabel alloc] init];
        self.trackInfoLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightMedium];
        self.trackInfoLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.9];
        [self.contentView addSubview:self.trackInfoLabel];

        // 4. 底部左侧：半透明胶囊「试听单曲」按钮
        self.previewPillButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.previewPillButton.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.32];
        self.previewPillButton.layer.cornerRadius = 17.0;
        [self.previewPillButton setImage:[UIImage systemImageNamed:@"speaker.slash"] forState:UIControlStateNormal];
        [self.previewPillButton setTitle:@"  试听单曲" forState:UIControlStateNormal];
        [self.previewPillButton setTitleColor:[UIColor colorWithWhite:1.0 alpha:0.85] forState:UIControlStateNormal];
        self.previewPillButton.tintColor = [UIColor colorWithWhite:1.0 alpha:0.85];
        self.previewPillButton.titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
        self.previewPillButton.contentEdgeInsets = UIEdgeInsetsMake(0, 14.0, 0, 14.0);
        [self.previewPillButton addTarget:self action:@selector(handlePlayTapped) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.previewPillButton];

        // 5. 底部右侧：添加/关注按钮 + 白色实心圆播放按钮
        UIImageSymbolConfiguration *addCfg = [UIImageSymbolConfiguration configurationWithPointSize:21.0
                                                                                             weight:UIImageSymbolWeightRegular];
        self.addButton = [UIButton buttonWithType:UIButtonTypeSystem];
        [self.addButton setImage:[UIImage systemImageNamed:@"plus.circle" withConfiguration:addCfg] forState:UIControlStateNormal];
        self.addButton.tintColor = [UIColor whiteColor];
        [self.addButton addTarget:self action:@selector(handleAddTapped) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.addButton];

        UIImageSymbolConfiguration *playCfg = [UIImageSymbolConfiguration configurationWithPointSize:15.0
                                                                                              weight:UIImageSymbolWeightBold];
        self.playButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.playButton.backgroundColor = [UIColor whiteColor];
        self.playButton.layer.cornerRadius = 18.0;
        [self.playButton setImage:[UIImage systemImageNamed:@"play.fill" withConfiguration:playCfg] forState:UIControlStateNormal];
        self.playButton.tintColor = [UIColor blackColor];
        [self.playButton addTarget:self action:@selector(handlePlayTapped) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.playButton];

        [self.coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.equalTo(self.contentView).offset(16.0);
            make.width.height.mas_equalTo(84.0);
        }];

        [self.moreButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.coverView);
            make.right.equalTo(self.contentView).offset(-12.0);
            make.width.height.mas_equalTo(32.0);
        }];

        [self.artistLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.coverView).offset(4.0);
            make.left.equalTo(self.coverView.mas_right).offset(14.0);
            make.right.equalTo(self.moreButton.mas_left).offset(-8.0);
        }];

        [self.releaseMetaLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.artistLabel.mas_bottom).offset(4.0);
            make.left.right.equalTo(self.artistLabel);
        }];

        [self.trackInfoLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.coverView.mas_bottom).offset(14.0);
            make.left.equalTo(self.coverView);
            make.right.equalTo(self.contentView).offset(-16.0);
        }];

        [self.previewPillButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.coverView);
            make.bottom.equalTo(self.contentView).offset(-16.0);
            make.height.mas_equalTo(34.0);
        }];

        [self.playButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self.contentView).offset(-16.0);
            make.centerY.equalTo(self.previewPillButton);
            make.width.height.mas_equalTo(36.0);
        }];

        [self.addButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self.playButton.mas_left).offset(-14.0);
            make.centerY.equalTo(self.previewPillButton);
            make.width.height.mas_equalTo(34.0);
        }];
    }
    return self;
}

- (void)configureWithItem:(SPHomeItem *)item isAdded:(BOOL)isAdded {
    self.contentView.backgroundColor = item.primaryColor;
    [self.coverView configurePrimary:item.secondaryColor
                           secondary:item.primaryColor
                              symbol:item.symbolName
                               badge:item.badgeLetter
                            coverURL:item.coverURL
                             isSmall:YES];
    self.artistLabel.text = item.title;
    self.releaseMetaLabel.text = item.subtitle;
    self.trackInfoLabel.text = item.tagText;

    UIImageSymbolConfiguration *addCfg = [UIImageSymbolConfiguration configurationWithPointSize:21.0
                                                                                         weight:UIImageSymbolWeightRegular];
    NSString *icon = isAdded ? @"checkmark.circle.fill" : @"plus.circle";
    [self.addButton setImage:[UIImage systemImageNamed:icon withConfiguration:addCfg] forState:UIControlStateNormal];
    self.addButton.tintColor = isAdded ? SPBrandGreenColor() : [UIColor whiteColor];
}

- (void)handlePlayTapped {
    if (self.onTapPlay) {
        self.onTapPlay();
    }
}

- (void)handleAddTapped {
    if (self.onTapAdd) {
        self.onTapAdd();
    }
}

@end

#pragma mark - 5. SPHomeSectionHeaderView（分区标题栏）

@interface SPHomeSectionHeaderView ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *actionButton;

@end

@implementation SPHomeSectionHeaderView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.font = [UIFont systemFontOfSize:21.0 weight:UIFontWeightBold];
        self.titleLabel.textColor = [UIColor labelColor];
        [self addSubview:self.titleLabel];

        self.actionButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.actionButton.titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
        [self.actionButton setTitleColor:[UIColor secondaryLabelColor] forState:UIControlStateNormal];
        [self.actionButton addTarget:self action:@selector(handleActionTapped) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:self.actionButton];

        [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self);
            make.bottom.equalTo(self).offset(-8.0);
            make.right.lessThanOrEqualTo(self.actionButton.mas_left).offset(-8.0);
        }];

        [self.actionButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self);
            make.centerY.equalTo(self.titleLabel);
        }];
    }
    return self;
}

- (void)configureWithTitle:(NSString *)title actionText:(NSString *)actionText {
    self.titleLabel.text = title;
    if (actionText.length > 0) {
        self.actionButton.hidden = NO;
        [self.actionButton setTitle:actionText forState:UIControlStateNormal];
    } else {
        self.actionButton.hidden = YES;
    }
}

- (void)handleActionTapped {
    if (self.onTapAction) {
        self.onTapAction();
    }
}

@end
