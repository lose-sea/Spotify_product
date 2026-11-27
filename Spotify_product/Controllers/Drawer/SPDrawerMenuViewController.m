//
//  SPDrawerMenuViewController.m
//  Spotify_MusicPlayer
//

#import "SPDrawerMenuViewController.h"
#import "SPConstants.h"
#import "SPThemeManager.h"
#import <Masonry/Masonry.h>

@interface SPDrawerMenuViewController ()

@property (nonatomic, strong) UIView *dimView;
@property (nonatomic, strong) UIView *drawerPanel;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) MASConstraint *scrollTopConstraint;
@property (nonatomic, strong) UISwitch *darkModeSwitch;
@property (nonatomic, assign) CGFloat drawerWidth;
@property (nonatomic, assign) BOOL isDismissing;

@end

@implementation SPDrawerMenuViewController

- (instancetype)initWithUsername:(NSString *)username {
    self = [super init];
    if (self) {
        _username = [username copy] ?: @"lose_sea";
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.drawerWidth = floor(CGRectGetWidth([UIScreen mainScreen].bounds) * 0.85);

    [self setupOverlayAndPanel];
    [self setupDrawerContent];
    [self setupPanGesture];
}

#pragma mark - 遮罩与抽屉面板

- (void)setupOverlayAndPanel {
    // 1. 全屏半透明遮罩（点击关闭抽屉）
    self.dimView = [[UIView alloc] initWithFrame:self.view.bounds];
    self.dimView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.dimView.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.62];
    self.dimView.alpha = 0.0;
    [self.view addSubview:self.dimView];

    UITapGestureRecognizer *tapDim = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleDimTapped)];
    [self.dimView addGestureRecognizer:tapDim];

    // 2. 左侧抽屉面板（初始位于屏幕左侧外，展开时滑入 x=0）
    self.drawerPanel = [[UIView alloc] initWithFrame:CGRectMake(-self.drawerWidth, 0, self.drawerWidth, CGRectGetHeight(self.view.bounds))];
    self.drawerPanel.autoresizingMask = UIViewAutoresizingFlexibleHeight;
    self.drawerPanel.backgroundColor = [UIColor secondarySystemBackgroundColor];
    [self.view addSubview:self.drawerPanel];
}

#pragma mark - 抽屉内部内容（对照截图 d580f317）

- (void)setupDrawerContent {
    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.drawerPanel addSubview:self.scrollView];

    UIView *contentView = [[UIView alloc] init];
    [self.scrollView addSubview:contentView];

    // 关键修复：直接通过窗口真实 safeAreaInsets.top 动态设置顶部偏移（不依赖 UITabBarController 透传）
    [self.scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        self.scrollTopConstraint = make.top.equalTo(self.drawerPanel).offset(64.0);
        make.left.right.bottom.equalTo(self.drawerPanel);
    }];

    [contentView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.scrollView);
        make.width.equalTo(self.scrollView);
    }];

    // 1. 顶部用户信息 + 添加帐号合并圆角卡片（严格对齐 d580f317）
    UIView *accountCard = [[UIView alloc] init];
    accountCard.backgroundColor = [UIColor tertiarySystemBackgroundColor];
    accountCard.layer.cornerRadius = 12.0;
    accountCard.clipsToBounds = YES;
    [contentView addSubview:accountCard];

    // 1a. 个人资料点击区
    UIControl *profileArea = [[UIControl alloc] init];
    [profileArea addTarget:self action:@selector(handleProfileTapped) forControlEvents:UIControlEventTouchUpInside];
    [accountCard addSubview:profileArea];

    UILabel *avatarLabel = [[UILabel alloc] init];
    avatarLabel.backgroundColor = [UIColor colorWithRed:200.0 / 255.0 green:122.0 / 255.0 blue:77.0 / 255.0 alpha:1.0];
    avatarLabel.text = self.username.length > 0 ? [[self.username substringToIndex:1] uppercaseString] : @"L";
    avatarLabel.textColor = [UIColor whiteColor];
    avatarLabel.font = [UIFont systemFontOfSize:24.0 weight:UIFontWeightBold];
    avatarLabel.textAlignment = NSTextAlignmentCenter;
    avatarLabel.layer.cornerRadius = 25.0;
    avatarLabel.clipsToBounds = YES;
    [profileArea addSubview:avatarLabel];

    UILabel *nameLabel = [[UILabel alloc] init];
    nameLabel.text = self.username;
    nameLabel.font = [UIFont systemFontOfSize:19.0 weight:UIFontWeightBold];
    nameLabel.textColor = [UIColor labelColor];
    [profileArea addSubview:nameLabel];

    UILabel *viewProfileLabel = [[UILabel alloc] init];
    viewProfileLabel.text = @"查看个人资料";
    viewProfileLabel.font = [UIFont systemFontOfSize:13.0];
    viewProfileLabel.textColor = [UIColor secondaryLabelColor];
    [profileArea addSubview:viewProfileLabel];

    UIView *cardDivider = [[UIView alloc] init];
    cardDivider.backgroundColor = [UIColor separatorColor];
    [accountCard addSubview:cardDivider];

    // 1b. 添加帐号行
    UIControl *addAccountRow = [[UIControl alloc] init];
    [addAccountRow addTarget:self action:@selector(handleComingSoon:) forControlEvents:UIControlEventTouchUpInside];
    addAccountRow.accessibilityLabel = @"添加帐号";
    [accountCard addSubview:addAccountRow];

    UIImageView *plusCircle = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"plus.circle.fill"]];
    plusCircle.tintColor = [UIColor secondaryLabelColor];
    [addAccountRow addSubview:plusCircle];

    UILabel *addAccountLabel = [[UILabel alloc] init];
    addAccountLabel.text = @"添加帐号";
    addAccountLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightMedium];
    addAccountLabel.textColor = [UIColor labelColor];
    [addAccountRow addSubview:addAccountLabel];

    [accountCard mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(contentView).offset(12.0);
        make.left.equalTo(contentView).offset(12.0);
        make.right.equalTo(contentView).offset(-12.0);
    }];

    [profileArea mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(accountCard);
        make.height.mas_equalTo(76.0);
    }];

    [avatarLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(profileArea).offset(14.0);
        make.centerY.equalTo(profileArea);
        make.width.height.mas_equalTo(50.0);
    }];

    [nameLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatarLabel.mas_right).offset(14.0);
        make.right.equalTo(profileArea).offset(-14.0);
        make.bottom.equalTo(avatarLabel.mas_centerY).offset(-1.0);
    }];

    [viewProfileLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(nameLabel);
        make.top.equalTo(avatarLabel.mas_centerY).offset(3.0);
    }];

    [cardDivider mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(profileArea.mas_bottom);
        make.left.right.equalTo(accountCard);
        make.height.mas_equalTo(0.5);
    }];

    [addAccountRow mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(cardDivider.mas_bottom);
        make.left.right.bottom.equalTo(accountCard);
        make.height.mas_equalTo(48.0);
    }];

    [plusCircle mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(addAccountRow).offset(18.0);
        make.centerY.equalTo(addAccountRow);
        make.width.height.mas_equalTo(24.0);
    }];

    [addAccountLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(plusCircle.mas_right).offset(14.0);
        make.centerY.equalTo(addAccountRow);
    }];

    // 2. 菜单列表项（对照 d580f317 顺序 + 下载内容 + 黑夜模式开关）
    UIStackView *menuStack = [[UIStackView alloc] init];
    menuStack.axis = UILayoutConstraintAxisVertical;
    menuStack.spacing = 2.0;
    [contentView addSubview:menuStack];

    [menuStack addArrangedSubview:[self buildMenuRowWithIcon:@"chart.xyaxis.line"
                                                       title:@"收听统计信息"
                                                    subtitle:@"全新"
                                               subtitleColor:[UIColor systemBlueColor]
                                                      action:@selector(handleComingSoon:)]];
    [menuStack addArrangedSubview:[self buildMenuRowWithIcon:@"clock.arrow.circlepath"
                                                       title:@"最近播放"
                                                    subtitle:nil
                                               subtitleColor:nil
                                                      action:@selector(handleRecentTapped)]];
    [menuStack addArrangedSubview:[self buildMenuRowWithIcon:@"arrow.down.circle"
                                                       title:@"下载内容"
                                                    subtitle:nil
                                               subtitleColor:nil
                                                      action:@selector(handleDownloadsTapped)]];
    [menuStack addArrangedSubview:[self buildMenuRowWithIcon:@"megaphone"
                                                       title:@"你的更新"
                                                    subtitle:nil
                                               subtitleColor:nil
                                                      action:@selector(handleComingSoon:)]];
    [menuStack addArrangedSubview:[self buildMenuRowWithIcon:@"gearshape"
                                                       title:@"设置和隐私"
                                                    subtitle:nil
                                               subtitleColor:nil
                                                      action:@selector(handleSettingsTapped)]];

    // 3. 黑夜模式一键切换行（内嵌 UISwitch，满足用户自定义需求）
    [menuStack addArrangedSubview:[self buildThemeToggleRow]];

    // 分隔线 + 退出登录
    UIView *bottomSep = [[UIView alloc] init];
    bottomSep.backgroundColor = [UIColor separatorColor];
    [contentView addSubview:bottomSep];

    UIControl *logoutRow = [self buildMenuRowWithIcon:@"rectangle.portrait.and.arrow.right"
                                                title:@"退出登录"
                                             subtitle:nil
                                        subtitleColor:nil
                                               action:@selector(handleLogoutTapped)];
    // 退出登录行文字和图标用红色突出
    for (UIView *sub in logoutRow.subviews) {
        if ([sub isKindOfClass:[UILabel class]]) {
            ((UILabel *)sub).textColor = [UIColor systemRedColor];
        } else if ([sub isKindOfClass:[UIImageView class]]) {
            sub.tintColor = [UIColor systemRedColor];
        }
    }
    [contentView addSubview:logoutRow];

    [menuStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(accountCard.mas_bottom).offset(14.0);
        make.left.right.equalTo(contentView);
    }];

    [bottomSep mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(menuStack.mas_bottom).offset(16.0);
        make.left.equalTo(contentView).offset(16.0);
        make.right.equalTo(contentView).offset(-16.0);
        make.height.mas_equalTo(0.5);
    }];

    [logoutRow mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(bottomSep.mas_bottom).offset(8.0);
        make.left.right.equalTo(contentView);
        make.bottom.equalTo(contentView).offset(-32.0);
    }];
}

- (UIControl *)buildMenuRowWithIcon:(NSString *)iconName
                              title:(NSString *)title
                           subtitle:(nullable NSString *)subtitle
                      subtitleColor:(nullable UIColor *)subtitleColor
                             action:(SEL)action {
    UIControl *row = [[UIControl alloc] init];
    row.accessibilityLabel = title;
    [row addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];

    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:20.0
                                                                                      weight:UIImageSymbolWeightRegular];
    UIImageView *iconView = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:iconName withConfiguration:cfg]];
    iconView.tintColor = [UIColor labelColor];
    iconView.contentMode = UIViewContentModeScaleAspectFit;
    [row addSubview:iconView];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = title;
    titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightMedium];
    titleLabel.textColor = [UIColor labelColor];
    [row addSubview:titleLabel];

    [row mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(subtitle.length > 0 ? 60.0 : 52.0);
    }];

    [iconView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(row).offset(18.0);
        make.centerY.equalTo(row);
        make.width.height.mas_equalTo(24.0);
    }];

    if (subtitle.length > 0) {
        UILabel *subLabel = [[UILabel alloc] init];
        subLabel.text = subtitle;
        subLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightMedium];
        subLabel.textColor = subtitleColor ?: [UIColor secondaryLabelColor];
        [row addSubview:subLabel];

        [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(iconView.mas_right).offset(16.0);
            make.right.equalTo(row).offset(-16.0);
            make.bottom.equalTo(row.mas_centerY).offset(1.0);
        }];

        [subLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.equalTo(titleLabel);
            make.top.equalTo(titleLabel.mas_bottom).offset(2.0);
        }];
    } else {
        [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(iconView.mas_right).offset(16.0);
            make.right.equalTo(row).offset(-16.0);
            make.centerY.equalTo(row);
        }];
    }

    return row;
}

- (UIView *)buildThemeToggleRow {
    UIView *row = [[UIView alloc] init];

    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:20.0
                                                                                      weight:UIImageSymbolWeightRegular];
    UIImageView *iconView = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"moon.stars" withConfiguration:cfg]];
    iconView.tintColor = [UIColor labelColor];
    iconView.contentMode = UIViewContentModeScaleAspectFit;
    [row addSubview:iconView];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = @"黑夜模式";
    titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightMedium];
    titleLabel.textColor = [UIColor labelColor];
    [row addSubview:titleLabel];

    self.darkModeSwitch = [[UISwitch alloc] init];
    self.darkModeSwitch.onTintColor = SPBrandGreenColor();
    self.darkModeSwitch.on = [SPThemeManager sharedManager].isDarkMode;
    [self.darkModeSwitch addTarget:self action:@selector(handleDarkModeSwitched:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:self.darkModeSwitch];

    [row mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(52.0);
    }];

    [iconView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(row).offset(18.0);
        make.centerY.equalTo(row);
        make.width.height.mas_equalTo(24.0);
    }];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(iconView.mas_right).offset(16.0);
        make.centerY.equalTo(row);
    }];

    [self.darkModeSwitch mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(row).offset(-18.0);
        make.centerY.equalTo(row);
    }];

    return row;
}

#pragma mark - 拖动手势关闭（带边界控制与速度吸附）

- (void)setupPanGesture {
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.view addGestureRecognizer:pan];
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    CGPoint translation = [pan translationInView:self.view];
    CGPoint velocity = [pan velocityInView:self.view];

    if (pan.state == UIGestureRecognizerStateChanged) {
        // 边界控制：只允许向左拖出屏幕（x ∈ [-drawerWidth, 0]），不允许向右拉脱左侧边缘
        CGFloat targetX = MIN(0.0, MAX(-self.drawerWidth, translation.x));
        CGRect frame = self.drawerPanel.frame;
        frame.origin.x = targetX;
        self.drawerPanel.frame = frame;

        CGFloat progress = 1.0 - (fabs(targetX) / self.drawerWidth);
        self.dimView.alpha = progress;
    } else if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        BOOL shouldClose = (translation.x < -self.drawerWidth * 0.35) || (velocity.x < -450.0);
        if (shouldClose) {
            [self dismissWithCompletion:nil];
        } else {
            // 未达到关闭阈值，弹簧回弹至完全展开态
            [UIView animateWithDuration:0.25
                                  delay:0
                 usingSpringWithDamping:0.9
                  initialSpringVelocity:0.5
                                options:UIViewAnimationOptionCurveEaseOut
                             animations:^{
                CGRect frame = self.drawerPanel.frame;
                frame.origin.x = 0.0;
                self.drawerPanel.frame = frame;
                self.dimView.alpha = 1.0;
            } completion:nil];
        }
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self updateTopSafeInset];
}

- (void)updateTopSafeInset {
    CGFloat topInset = self.view.window.safeAreaInsets.top;
    if (topInset < 20.0) {
        topInset = self.view.safeAreaInsets.top;
    }
    if (topInset < 20.0) {
        topInset = 59.0; // 灵动岛机型保底值
    }
    [self.scrollTopConstraint setOffset:(topInset + 6.0)];
}

#pragma mark - 展开 / 收起动画

- (void)showInParentViewController:(UIViewController *)parentVC {
    [parentVC addChildViewController:self];
    self.view.frame = parentVC.view.bounds;
    self.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [parentVC.view addSubview:self.view];
    [self didMoveToParentViewController:parentVC];

    [self updateTopSafeInset];
    [self.drawerPanel layoutIfNeeded];

    self.darkModeSwitch.on = [SPThemeManager sharedManager].isDarkMode;

    [UIView animateWithDuration:0.28
                          delay:0
         usingSpringWithDamping:0.92
          initialSpringVelocity:0.6
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        CGRect frame = self.drawerPanel.frame;
        frame.origin.x = 0.0;
        self.drawerPanel.frame = frame;
        self.dimView.alpha = 1.0;
    } completion:nil];
}

- (void)dismissWithCompletion:(void (^)(void))completion {
    if (self.isDismissing) {
        return;
    }
    self.isDismissing = YES;

    [UIView animateWithDuration:0.22
                          delay:0
                        options:UIViewAnimationOptionCurveEaseIn
                     animations:^{
        CGRect frame = self.drawerPanel.frame;
        frame.origin.x = -self.drawerWidth;
        self.drawerPanel.frame = frame;
        self.dimView.alpha = 0.0;
    } completion:^(BOOL finished) {
        [self willMoveToParentViewController:nil];
        [self.view removeFromSuperview];
        [self removeFromParentViewController];
        if (completion) {
            completion();
        }
    }];
}

#pragma mark - Actions

- (void)handleDimTapped {
    [self dismissWithCompletion:nil];
}

- (void)handleProfileTapped {
    __weak typeof(self) weakSelf = self;
    [self dismissWithCompletion:^{
        if (weakSelf.onTapProfile) {
            weakSelf.onTapProfile();
        }
    }];
}

- (void)handleRecentTapped {
    __weak typeof(self) weakSelf = self;
    [self dismissWithCompletion:^{
        if (weakSelf.onTapRecent) {
            weakSelf.onTapRecent();
        }
    }];
}

- (void)handleDownloadsTapped {
    __weak typeof(self) weakSelf = self;
    [self dismissWithCompletion:^{
        if (weakSelf.onTapDownloads) {
            weakSelf.onTapDownloads();
        }
    }];
}

- (void)handleSettingsTapped {
    __weak typeof(self) weakSelf = self;
    [self dismissWithCompletion:^{
        if (weakSelf.onTapSettings) {
            weakSelf.onTapSettings();
        }
    }];
}

- (void)handleDarkModeSwitched:(UISwitch *)sender {
    if (sender.isOn != [SPThemeManager sharedManager].isDarkMode) {
        [[SPThemeManager sharedManager] toggleTheme];
    }
}

- (void)handleLogoutTapped {
    __weak typeof(self) weakSelf = self;
    [self dismissWithCompletion:^{
        if (weakSelf.onLogout) {
            weakSelf.onLogout();
        }
    }];
}

- (void)handleComingSoon:(UIControl *)sender {
    NSString *title = sender.accessibilityLabel ?: @"功能提示";
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:@"该功能将在后续阶段接入真实数据后完善。"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
