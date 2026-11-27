//
//  SPProfileViewController.m
//  Spotify_MusicPlayer
//

#import "SPProfileViewController.h"
#import "SPConstants.h"
#import "SPUserService.h"
#import "SPToastView.h"
#import <Masonry/Masonry.h>

@interface SPProfileViewController ()

@property (nonatomic, strong) UIView *headerBackgroundView;
@property (nonatomic, strong) CAGradientLayer *headerGradient;
@property (nonatomic, strong) UILabel *avatarLabel;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UIButton *editButton;

@end

@implementation SPProfileViewController

- (instancetype)initWithUsername:(NSString *)username {
    self = [super init];
    if (self) {
        _username = [username copy] ?: @"lose_sea";
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    [self setupUI];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
    UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
    [appearance configureWithTransparentBackground];
    self.navigationController.navigationBar.standardAppearance = appearance;
    self.navigationController.navigationBar.scrollEdgeAppearance = appearance;
    self.navigationController.navigationBar.tintColor = [UIColor whiteColor];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.headerGradient.frame = self.headerBackgroundView.bounds;
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        self.editButton.layer.borderColor = [UIColor separatorColor].CGColor;
        [self updateHeaderGradient];
    }
}

#pragma mark - UI 搭建

- (void)setupUI {
    // 1. 顶部暖棕渐变背景（提取自头像主色 #C87A4D）
    self.headerBackgroundView = [[UIView alloc] init];
    [self.view addSubview:self.headerBackgroundView];

    self.headerGradient = [CAGradientLayer layer];
    self.headerGradient.startPoint = CGPointMake(0.5, 0.0);
    self.headerGradient.endPoint = CGPointMake(0.5, 1.0);
    [self.headerBackgroundView.layer addSublayer:self.headerGradient];
    [self updateHeaderGradient];

    // 2. 大圆形头像（88x88pt）
    self.avatarLabel = [[UILabel alloc] init];
    self.avatarLabel.backgroundColor = [UIColor colorWithRed:200.0 / 255.0 green:122.0 / 255.0 blue:77.0 / 255.0 alpha:1.0];
    self.avatarLabel.textColor = [UIColor whiteColor];
    self.avatarLabel.font = [UIFont systemFontOfSize:38.0 weight:UIFontWeightBold];
    self.avatarLabel.textAlignment = NSTextAlignmentCenter;
    self.avatarLabel.layer.cornerRadius = 44.0;
    self.avatarLabel.clipsToBounds = YES;
    [self.view addSubview:self.avatarLabel];

    // 3. 用户名 + 关注统计
    self.nameLabel = [[UILabel alloc] init];
    self.nameLabel.font = [UIFont systemFontOfSize:26.0 weight:UIFontWeightBold];
    self.nameLabel.textColor = [UIColor labelColor];
    [self.view addSubview:self.nameLabel];

    UILabel *statsLabel = [[UILabel alloc] init];
    statsLabel.text = @"0 位粉丝 ・ 3 位关注中";
    statsLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    statsLabel.textColor = [UIColor secondaryLabelColor];
    [self.view addSubview:statsLabel];

    // 4. 圆角描边「编辑」按钮
    self.editButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.editButton setTitle:@"编辑" forState:UIControlStateNormal];
    [self.editButton setTitleColor:[UIColor labelColor] forState:UIControlStateNormal];
    self.editButton.titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightBold];
    self.editButton.layer.cornerRadius = 16.0;
    self.editButton.layer.borderWidth = 1.0;
    self.editButton.layer.borderColor = [UIColor separatorColor].CGColor;
    self.editButton.contentEdgeInsets = UIEdgeInsetsMake(0, 18.0, 0, 18.0);
    [self.editButton addTarget:self action:@selector(handleEditTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.editButton];

    // 5. 公开歌单区
    UILabel *playlistHeader = [[UILabel alloc] init];
    playlistHeader.text = @"公开歌单";
    playlistHeader.font = [UIFont systemFontOfSize:19.0 weight:UIFontWeightBold];
    playlistHeader.textColor = [UIColor labelColor];
    [self.view addSubview:playlistHeader];

    UILabel *emptyHint = [[UILabel alloc] init];
    emptyHint.text = @"暂无公开歌单，点击底部「+ 创建」即可新建你的第一张歌单。";
    emptyHint.font = [UIFont systemFontOfSize:14.0];
    emptyHint.textColor = [UIColor secondaryLabelColor];
    emptyHint.numberOfLines = 0;
    [self.view addSubview:emptyHint];

    [self.headerBackgroundView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self.view);
        make.height.mas_equalTo(260.0);
    }];

    [self.avatarLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(16.0);
        make.left.equalTo(self.view).offset(SPPageHorizontalMargin);
        make.width.height.mas_equalTo(88.0);
    }];

    [self.nameLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.avatarLabel.mas_right).offset(16.0);
        make.right.equalTo(self.view).offset(-SPPageHorizontalMargin);
        make.bottom.equalTo(self.avatarLabel.mas_centerY).offset(-2.0);
    }];

    [statsLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.nameLabel);
        make.top.equalTo(self.avatarLabel.mas_centerY).offset(6.0);
    }];

    [self.editButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.avatarLabel.mas_bottom).offset(20.0);
        make.left.equalTo(self.avatarLabel);
        make.height.mas_equalTo(32.0);
    }];

    [playlistHeader mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.editButton.mas_bottom).offset(32.0);
        make.left.equalTo(self.view).offset(SPPageHorizontalMargin);
        make.right.equalTo(self.view).offset(-SPPageHorizontalMargin);
    }];

    [emptyHint mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(playlistHeader.mas_bottom).offset(12.0);
        make.left.right.equalTo(playlistHeader);
    }];

    [self refreshUserInfo];
}

- (void)updateHeaderGradient {
    UIColor *topColor = [UIColor colorWithRed:150.0 / 255.0 green:88.0 / 255.0 blue:52.0 / 255.0 alpha:0.85];
    self.headerGradient.colors = @[
        (id)topColor.CGColor,
        (id)[UIColor systemBackgroundColor].CGColor
    ];
}

- (void)refreshUserInfo {
    self.nameLabel.text = self.username;
    self.avatarLabel.text = self.username.length > 0 ? [[self.username substringToIndex:1] uppercaseString] : @"L";
}

- (void)handleEditTapped {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"修改昵称"
                                                                   message:@"修改后将持久化保存至本地数据库"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField * _Nonnull textField) {
        textField.text = self.username;
        textField.placeholder = @"输入新昵称";
    }];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        NSString *newName = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (newName.length > 0) {
            weakSelf.username = newName;
            [weakSelf refreshUserInfo];
            [[SPUserService sharedService] updateNickname:newName completion:^(BOOL success) {
                if (success) [SPToastView showMessage:@"昵称已更新"];
            }];
        }
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
