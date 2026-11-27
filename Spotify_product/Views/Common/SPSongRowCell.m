//
//  SPSongRowCell.m
//  Spotify_MusicPlayer
//

#import "SPSongRowCell.h"
#import "SPConstants.h"
#import "UIImageView+SPCover.h"
#import <Masonry/Masonry.h>

@interface SPSongRowCell ()

@property (nonatomic, strong) UILabel *indexLabel;
@property (nonatomic, strong) UIImageView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIImageView *downloadedBadge;
@property (nonatomic, strong) UIButton *moreButton;

@end

@implementation SPSongRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    self.indexLabel = [[UILabel alloc] init];
    self.indexLabel.font = [UIFont monospacedDigitSystemFontOfSize:13.0 weight:UIFontWeightMedium];
    self.indexLabel.textColor = [UIColor secondaryLabelColor];
    self.indexLabel.textAlignment = NSTextAlignmentCenter;
    self.indexLabel.hidden = YES;
    [self.contentView addSubview:self.indexLabel];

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

    self.downloadedBadge = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"arrow.down.circle.fill"]];
    self.downloadedBadge.tintColor = SPBrandGreenColor();
    self.downloadedBadge.hidden = YES;
    [self.contentView addSubview:self.downloadedBadge];

    self.subtitleLabel = [[UILabel alloc] init];
    self.subtitleLabel.font = [UIFont systemFontOfSize:13.0];
    self.subtitleLabel.textColor = [UIColor secondaryLabelColor];
    [self.contentView addSubview:self.subtitleLabel];

    self.moreButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.moreButton setImage:[UIImage systemImageNamed:@"ellipsis"] forState:UIControlStateNormal];
    self.moreButton.tintColor = [UIColor secondaryLabelColor];
    [self.moreButton addTarget:self action:@selector(handleMoreTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.moreButton];

    [self.coverView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.contentView).offset(SPPageHorizontalMargin);
        make.centerY.equalTo(self.contentView);
        make.width.height.mas_equalTo(48.0);
    }];

    [self.indexLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.coverView);
    }];

    [self.moreButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.contentView).offset(-8.0);
        make.centerY.equalTo(self.contentView);
        make.width.height.mas_equalTo(40.0);
    }];

    [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.coverView.mas_right).offset(12.0);
        make.right.equalTo(self.moreButton.mas_left).offset(-6.0);
        make.bottom.equalTo(self.contentView.mas_centerY).offset(-1.0);
    }];

    [self.downloadedBadge mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.titleLabel);
        make.top.equalTo(self.contentView.mas_centerY).offset(4.0);
        make.width.height.mas_equalTo(14.0);
    }];

    [self.subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.titleLabel);
        make.right.equalTo(self.titleLabel);
        make.top.equalTo(self.contentView.mas_centerY).offset(3.0);
    }];
}

- (void)configureWithSong:(SPSongModel *)song
             isPlayingNow:(BOOL)isPlayingNow
             isDownloaded:(BOOL)isDownloaded
               indexLabel:(nullable NSString *)indexLabel {
    self.titleLabel.text = song.title ?: @"";
    self.titleLabel.textColor = isPlayingNow ? SPBrandGreenColor() :
        (song.playability == SPSongPlayabilityUnavailable ? [UIColor tertiaryLabelColor] : [UIColor labelColor]);

    NSString *sub = song.artistName ?: @"未知艺人";
    if (song.albumName.length > 0) {
        sub = [NSString stringWithFormat:@"%@・%@", sub, song.albumName];
    }
    if (song.source == SPDataSourceTypeITunes) {
        sub = [NSString stringWithFormat:@"[试听30s] %@", sub];
    } else if (song.playability == SPSongPlayabilityTrial) {
        sub = [NSString stringWithFormat:@"[试听45s] %@", sub];
    }
    self.subtitleLabel.text = sub;

    self.downloadedBadge.hidden = !isDownloaded;
    [self.subtitleLabel mas_updateConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.titleLabel).offset(isDownloaded ? 18.0 : 0.0);
    }];

    if (indexLabel.length > 0 && song.coverURL.length == 0) {
        self.coverView.hidden = YES;
        self.indexLabel.hidden = NO;
        self.indexLabel.text = indexLabel;
    } else {
        self.coverView.hidden = NO;
        self.indexLabel.hidden = YES;
        UIImage *placeholder = [UIImage systemImageNamed:@"music.note"];
        self.coverView.tintColor = [UIColor secondaryLabelColor];
        [self.coverView sp_setCoverURL:song.coverURL dimension:300 placeholder:placeholder completion:nil];
    }
}

- (void)handleMoreTapped {
    if (self.onTapMore) {
        self.onTapMore();
    }
}

@end
