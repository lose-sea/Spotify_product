//
//  SPSearchCells.m
//  Spotify_MusicPlayer
//

#import "SPSearchCells.h"
#import "SPConstants.h"
#import "UIImageView+SPCover.h"
#import <Masonry/Masonry.h>

static UIColor *SPColorFromHex(uint32_t hex) {
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                           green:((hex >> 8) & 0xFF) / 255.0
                            blue:(hex & 0xFF) / 255.0
                           alpha:1.0];
}

@implementation SPBrowseCategoryItem
+ (instancetype)itemWithTitle:(NSString *)title cardColor:(uint32_t)hex accent:(uint32_t)accentHex symbol:(NSString *)symbol {
    SPBrowseCategoryItem *item = [[SPBrowseCategoryItem alloc] init];
    item.title = title;
    item.cardColor = SPColorFromHex(hex);
    item.artworkAccentColor = SPColorFromHex(accentHex);
    item.symbolName = symbol;
    return item;
}
@end

@implementation SPSearchRecordItem
+ (instancetype)itemWithTitle:(NSString *)title subtitle:(NSString *)subtitle isArtist:(BOOL)isArtist color:(uint32_t)hex badge:(NSString *)badge {
    SPSearchRecordItem *item = [[SPSearchRecordItem alloc] init];
    item.title = title;
    item.subtitle = subtitle;
    item.isArtist = isArtist;
    item.coverColor = SPColorFromHex(hex);
    item.badgeText = badge;
    return item;
}
@end

#pragma mark - 1. SPBrowseCategoryCell（彩色倾斜真实封面分类卡，对照 411a）

@interface SPBrowseCategoryCell ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIImageView *tiltedArtworkView;
@end

@implementation SPBrowseCategoryCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.contentView.layer.cornerRadius = 6.0;
        self.contentView.clipsToBounds = YES;

        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightBold];
        self.titleLabel.textColor = [UIColor whiteColor];
        self.titleLabel.numberOfLines = 2;
        [self.contentView addSubview:self.titleLabel];

        self.tiltedArtworkView = [[UIImageView alloc] init];
        self.tiltedArtworkView.contentMode = UIViewContentModeScaleAspectFill;
        self.tiltedArtworkView.layer.cornerRadius = 4.0;
        self.tiltedArtworkView.clipsToBounds = YES;
        self.tiltedArtworkView.layer.shadowColor = [UIColor blackColor].CGColor;
        self.tiltedArtworkView.layer.shadowOpacity = 0.35;
        self.tiltedArtworkView.layer.shadowRadius = 6.0;
        self.tiltedArtworkView.transform = CGAffineTransformMakeRotation(24.0 * M_PI / 180.0);
        [self.contentView addSubview:self.tiltedArtworkView];

        [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.contentView).offset(12.0);
            make.left.equalTo(self.contentView).offset(12.0);
            make.right.equalTo(self.contentView).offset(-56.0);
        }];

        [self.tiltedArtworkView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self.contentView).offset(10.0);
            make.bottom.equalTo(self.contentView).offset(10.0);
            make.width.height.mas_equalTo(64.0);
        }];
    }
    return self;
}

- (void)configureWithItem:(SPBrowseCategoryItem *)item {
    self.contentView.backgroundColor = item.cardColor;
    self.titleLabel.text = item.title;
    self.tiltedArtworkView.backgroundColor = item.artworkAccentColor;
    if (item.coverURL.length > 0) {
        [self.tiltedArtworkView sp_setCoverURL:item.coverURL dimension:300 placeholder:nil completion:nil];
    } else {
        self.tiltedArtworkView.image = [UIImage systemImageNamed:item.symbolName ?: @"music.note"];
        self.tiltedArtworkView.tintColor = [UIColor colorWithWhite:1.0 alpha:0.85];
    }
}

@end

#pragma mark - 2. SPDiscoverVerticalCell（发现新内容竖版真实图卡，对照 411a）

@interface SPDiscoverVerticalCell ()
@property (nonatomic, strong) UIImageView *photoView;
@property (nonatomic, strong) CAGradientLayer *bottomGradient;
@property (nonatomic, strong) UILabel *tagLabel;
@end

@implementation SPDiscoverVerticalCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.contentView.layer.cornerRadius = 10.0;
        self.contentView.clipsToBounds = YES;

        self.photoView = [[UIImageView alloc] init];
        self.photoView.contentMode = UIViewContentModeScaleAspectFill;
        self.photoView.clipsToBounds = YES;
        [self.contentView addSubview:self.photoView];
        [self.photoView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(self.contentView);
        }];

        self.bottomGradient = [CAGradientLayer layer];
        self.bottomGradient.colors = @[
            (id)[UIColor clearColor].CGColor,
            (id)[UIColor colorWithWhite:0.0 alpha:0.75].CGColor
        ];
        self.bottomGradient.locations = @[@0.45, @1.0];
        [self.contentView.layer addSublayer:self.bottomGradient];

        self.tagLabel = [[UILabel alloc] init];
        self.tagLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightBold];
        self.tagLabel.textColor = [UIColor whiteColor];
        self.tagLabel.numberOfLines = 2;
        [self.contentView addSubview:self.tagLabel];

        [self.tagLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.contentView).offset(10.0);
            make.right.equalTo(self.contentView).offset(-10.0);
            make.bottom.equalTo(self.contentView).offset(-12.0);
        }];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.bottomGradient.frame = self.contentView.bounds;
}

- (void)configureWithItem:(SPBrowseCategoryItem *)item {
    self.contentView.backgroundColor = item.cardColor;
    self.tagLabel.text = item.title;
    if (item.coverURL.length > 0) {
        [self.photoView sp_setCoverURL:item.coverURL dimension:300 placeholder:nil completion:nil];
    } else {
        self.photoView.image = nil;
    }
}

@end

#pragma mark - 3. SPSearchHistoryRowCell

@interface SPSearchHistoryRowCell ()
@property (nonatomic, strong) UIView *coverBox;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIButton *deleteButton;
@end

@implementation SPSearchHistoryRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        self.coverBox = [[UIView alloc] init];
        self.coverBox.layer.cornerRadius = SPCardCornerRadius;
        self.coverBox.clipsToBounds = YES;
        [self.contentView addSubview:self.coverBox];

        self.badgeLabel = [[UILabel alloc] init];
        self.badgeLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightBold];
        self.badgeLabel.textColor = [UIColor whiteColor];
        self.badgeLabel.textAlignment = NSTextAlignmentCenter;
        [self.coverBox addSubview:self.badgeLabel];

        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
        self.titleLabel.textColor = [UIColor labelColor];
        [self.contentView addSubview:self.titleLabel];

        self.subtitleLabel = [[UILabel alloc] init];
        self.subtitleLabel.font = [UIFont systemFontOfSize:13.0];
        self.subtitleLabel.textColor = [UIColor secondaryLabelColor];
        [self.contentView addSubview:self.subtitleLabel];

        self.deleteButton = [UIButton buttonWithType:UIButtonTypeSystem];
        [self.deleteButton setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
        self.deleteButton.tintColor = [UIColor secondaryLabelColor];
        [self.deleteButton addTarget:self action:@selector(handleDelete) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.deleteButton];

        [self.coverBox mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.contentView).offset(SPPageHorizontalMargin);
            make.centerY.equalTo(self.contentView);
            make.width.height.mas_equalTo(44.0);
        }];
        [self.badgeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.center.equalTo(self.coverBox);
        }];
        [self.deleteButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self.contentView).offset(-10.0);
            make.centerY.equalTo(self.contentView);
            make.width.height.mas_equalTo(36.0);
        }];
        [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.coverBox.mas_right).offset(12.0);
            make.right.equalTo(self.deleteButton.mas_left).offset(-6.0);
            make.bottom.equalTo(self.contentView.mas_centerY).offset(-1.0);
        }];
        [self.subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.equalTo(self.titleLabel);
            make.top.equalTo(self.contentView.mas_centerY).offset(3.0);
        }];
    }
    return self;
}

- (void)configureWithItem:(SPSearchRecordItem *)item showDelete:(BOOL)showDelete {
    self.coverBox.backgroundColor = item.coverColor;
    self.coverBox.layer.cornerRadius = item.isArtist ? 22.0 : SPCardCornerRadius;
    self.badgeLabel.text = item.badgeText;
    self.titleLabel.text = item.title;
    self.subtitleLabel.text = item.subtitle;
    self.deleteButton.hidden = !showDelete;
}

- (void)handleDelete {
    if (self.onTapDelete) self.onTapDelete();
}

@end

#pragma mark - 4. SPSearchEntityRowCell（带真实封面的专辑/艺人/歌单搜索结果行）

@interface SPSearchEntityRowCell ()
@property (nonatomic, strong) UIImageView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@end

@implementation SPSearchEntityRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.accessoryType = UITableViewCellAccessoryDisclosureIndicator;

        self.coverView = [[UIImageView alloc] init];
        self.coverView.backgroundColor = [UIColor secondarySystemBackgroundColor];
        self.coverView.contentMode = UIViewContentModeScaleAspectFill;
        self.coverView.clipsToBounds = YES;
        [self.contentView addSubview:self.coverView];

        self.titleLabel = [[UILabel alloc] init];
        self.titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
        self.titleLabel.textColor = [UIColor labelColor];
        [self.contentView addSubview:self.titleLabel];

        self.subtitleLabel = [[UILabel alloc] init];
        self.subtitleLabel.font = [UIFont systemFontOfSize:13.0];
        self.subtitleLabel.textColor = [UIColor secondaryLabelColor];
        [self.contentView addSubview:self.subtitleLabel];

        [self.coverView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.contentView).offset(SPPageHorizontalMargin);
            make.centerY.equalTo(self.contentView);
            make.width.height.mas_equalTo(48.0);
        }];
        [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.coverView.mas_right).offset(12.0);
            make.right.equalTo(self.contentView).offset(-12.0);
            make.bottom.equalTo(self.contentView.mas_centerY).offset(-1.0);
        }];
        [self.subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.equalTo(self.titleLabel);
            make.top.equalTo(self.contentView.mas_centerY).offset(3.0);
        }];
    }
    return self;
}

- (void)configureWithTitle:(NSString *)title subtitle:(NSString *)subtitle coverURL:(nullable NSString *)coverURL isCircle:(BOOL)isCircle {
    self.titleLabel.text = title;
    self.subtitleLabel.text = subtitle;
    self.coverView.layer.cornerRadius = isCircle ? 24.0 : SPCardCornerRadius;
    [self.coverView sp_setCoverURL:coverURL dimension:300 placeholder:[UIImage systemImageNamed:(isCircle ? @"person.fill" : @"music.note")] completion:nil];
}

@end
