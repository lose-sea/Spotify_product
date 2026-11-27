//
//  SPLoginViewController.m
//  Spotify_MusicPlayer
//
//  高度还原 Spotify iOS 原版登录页：
//  顶部原版绿色声波 Logo + 粗体标语 + 字段上方左对齐标签 + 绿色胶囊主按钮 + 圆角描边注册按钮。
//

#import "SPLoginViewController.h"
#import "SPConstants.h"
#import "SPThemeManager.h"
#import "SPUserService.h"
#import <Masonry/Masonry.h>

@interface SPLoginViewController () <UITextFieldDelegate>

@property (nonatomic, strong) UITextField *usernameField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UILabel *errorLabel;
@property (nonatomic, strong) UIButton *loginButton;
@property (nonatomic, strong) UIButton *registerButton;
@property (nonatomic, strong) UIButton *togglePasswordButton;

@end

@implementation SPLoginViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    // 使用系统原生动态背景色（默认由 SPThemeManager 设为黑夜模式）
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    [self setupNavigationBar];
    [self setupUI];
}

#pragma mark - 导航栏配置

- (void)setupNavigationBar {
    // 透明无底线导航栏，与原版 Spotify 沉浸式顶部一致
    UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
    [appearance configureWithTransparentBackground];
    self.navigationController.navigationBar.standardAppearance = appearance;
    self.navigationController.navigationBar.scrollEdgeAppearance = appearance;

    // 右上角保留黑夜/白天快捷切换图标
    UIBarButtonItem *themeItem = [[UIBarButtonItem alloc] initWithImage:[self themeIconImage]
                                                                  style:UIBarButtonItemStylePlain
                                                                 target:self
                                                                 action:@selector(handleToggleTheme)];
    themeItem.tintColor = [UIColor labelColor];
    self.navigationItem.rightBarButtonItem = themeItem;
}

- (UIImage *)themeIconImage {
    NSString *symbolName = [SPThemeManager sharedManager].isDarkMode ? @"sun.max.fill" : @"moon.fill";
    return [UIImage systemImageNamed:symbolName];
}

#pragma mark - UI 搭建（原版 Spotify 布局与间距）

- (void)setupUI {
    // 1. 原版 Spotify 绿色声波 Logo（来自 Assets.xcassets/SpotifyLogo）
    UIImageView *logoImageView = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"SpotifyLogo"]];
    logoImageView.contentMode = UIViewContentModeScaleAspectFit;
    [self.view addSubview:logoImageView];

    // 2. Spotify 原版风格粗体标语
    UILabel *headlineLabel = [[UILabel alloc] init];
    headlineLabel.text = @"数百万首歌曲。\n在 Spotify 上免费畅听。";
    headlineLabel.font = [UIFont systemFontOfSize:26.0 weight:UIFontWeightBold];
    headlineLabel.textColor = [UIColor labelColor];
    headlineLabel.textAlignment = NSTextAlignmentCenter;
    headlineLabel.numberOfLines = 2;
    [self.view addSubview:headlineLabel];

    // 3. 用户名区域（原版字段标签在输入框上方左对齐）
    UILabel *userTitleLabel = [self buildFieldTitleLabel:@"邮箱或用户名"];
    [self.view addSubview:userTitleLabel];

    self.usernameField = [self buildInputFieldWithPlaceholder:@"请输入用户名或邮箱"
                                                       secure:NO
                                                returnKeyType:UIReturnKeyNext];
    self.usernameField.text = @"lose_sea";
    [self.view addSubview:self.usernameField];

    // 4. 密码区域
    UILabel *pwdTitleLabel = [self buildFieldTitleLabel:@"密码"];
    [self.view addSubview:pwdTitleLabel];

    self.passwordField = [self buildInputFieldWithPlaceholder:@"请输入密码（至少 6 位）"
                                                       secure:YES
                                                returnKeyType:UIReturnKeyDone];
    self.passwordField.text = @"123456";
    self.togglePasswordButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.togglePasswordButton setImage:[UIImage systemImageNamed:@"eye.slash"] forState:UIControlStateNormal];
    self.togglePasswordButton.tintColor = [UIColor secondaryLabelColor];
    self.togglePasswordButton.frame = CGRectMake(0, 0, 44.0, 44.0);
    [self.togglePasswordButton addTarget:self
                                  action:@selector(handleTogglePasswordVisibility)
                        forControlEvents:UIControlEventTouchUpInside];
    self.passwordField.rightView = self.togglePasswordButton;
    self.passwordField.rightViewMode = UITextFieldViewModeAlways;
    [self.view addSubview:self.passwordField];

    // 5. 错误提示文字（默认隐藏）
    self.errorLabel = [[UILabel alloc] init];
    self.errorLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    self.errorLabel.textColor = [UIColor systemRedColor];
    self.errorLabel.numberOfLines = 0;
    self.errorLabel.hidden = YES;
    [self.view addSubview:self.errorLabel];

    // 6. 原版 Spotify 品牌绿全圆角主按钮
    self.loginButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.loginButton.backgroundColor = SPBrandGreenColor();
    [self.loginButton setTitle:@"登录" forState:UIControlStateNormal];
    [self.loginButton setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    self.loginButton.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightBold];
    self.loginButton.layer.cornerRadius = 25.0;
    [self.loginButton addTarget:self
                         action:@selector(handleLoginTapped)
               forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.loginButton];

    // 7. 原版 Spotify 圆角描边次按钮（免费注册）
    self.registerButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.registerButton setTitle:@"免费注册" forState:UIControlStateNormal];
    [self.registerButton setTitleColor:[UIColor labelColor] forState:UIControlStateNormal];
    self.registerButton.titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightBold];
    self.registerButton.layer.cornerRadius = 25.0;
    self.registerButton.layer.borderWidth = 1.0;
    self.registerButton.layer.borderColor = [UIColor separatorColor].CGColor;
    [self.registerButton addTarget:self
                            action:@selector(handleRegisterTapped)
                  forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.registerButton];

    // 8. 底部提示标识
    UILabel *mockBadge = [[UILabel alloc] init];
    mockBadge.text = @"演示账号：lose_sea / 123456（WCDB + Keychain 持久化）";
    mockBadge.font = [UIFont systemFontOfSize:12.0];
    mockBadge.textColor = [UIColor tertiaryLabelColor];
    mockBadge.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:mockBadge];

    // Masonry 布局约束
    [logoImageView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(28.0);
        make.centerX.equalTo(self.view);
        make.width.height.mas_equalTo(64.0);
    }];

    [headlineLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(logoImageView.mas_bottom).offset(20.0);
        make.left.equalTo(self.view).offset(28.0);
        make.right.equalTo(self.view).offset(-28.0);
    }];

    [userTitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(headlineLabel.mas_bottom).offset(36.0);
        make.left.equalTo(self.view).offset(28.0);
        make.right.equalTo(self.view).offset(-28.0);
    }];

    [self.usernameField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(userTitleLabel.mas_bottom).offset(8.0);
        make.left.right.equalTo(userTitleLabel);
        make.height.mas_equalTo(48.0);
    }];

    [pwdTitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.usernameField.mas_bottom).offset(18.0);
        make.left.right.equalTo(userTitleLabel);
    }];

    [self.passwordField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(pwdTitleLabel.mas_bottom).offset(8.0);
        make.left.right.height.equalTo(self.usernameField);
    }];

    [self.errorLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.passwordField.mas_bottom).offset(10.0);
        make.left.right.equalTo(userTitleLabel);
    }];

    [self.loginButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.errorLabel.mas_bottom).offset(24.0);
        make.left.right.equalTo(userTitleLabel);
        make.height.mas_equalTo(50.0);
    }];

    [self.registerButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.loginButton.mas_bottom).offset(14.0);
        make.left.right.height.equalTo(self.loginButton);
    }];

    [mockBadge mas_makeConstraints:^(MASConstraintMaker *make) {
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom).offset(-16.0);
        make.centerX.equalTo(self.view);
    }];
}

- (UILabel *)buildFieldTitleLabel:(NSString *)title {
    UILabel *label = [[UILabel alloc] init];
    label.text = title;
    label.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightBold];
    label.textColor = [UIColor labelColor];
    return label;
}

- (UITextField *)buildInputFieldWithPlaceholder:(NSString *)placeholder
                                         secure:(BOOL)secure
                                  returnKeyType:(UIReturnKeyType)returnKeyType {
    UITextField *field = [[UITextField alloc] init];
    field.backgroundColor = [UIColor secondarySystemBackgroundColor];
    field.textColor = [UIColor labelColor];
    field.font = [UIFont systemFontOfSize:15.0];
    field.layer.cornerRadius = 6.0;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.secureTextEntry = secure;
    field.returnKeyType = returnKeyType;
    field.delegate = self;
    field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:placeholder
                                                                  attributes:@{
        NSForegroundColorAttributeName: [UIColor secondaryLabelColor]
    }];

    UIView *leftPad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14.0, 1.0)];
    field.leftView = leftPad;
    field.leftViewMode = UITextFieldViewModeAlways;
    return field;
}

#pragma mark - 交互事件

- (void)handleToggleTheme {
    [[SPThemeManager sharedManager] toggleTheme];
    self.navigationItem.rightBarButtonItem.image = [self themeIconImage];
}

- (void)handleTogglePasswordVisibility {
    self.passwordField.secureTextEntry = !self.passwordField.secureTextEntry;
    NSString *icon = self.passwordField.secureTextEntry ? @"eye.slash" : @"eye";
    [self.togglePasswordButton setImage:[UIImage systemImageNamed:icon] forState:UIControlStateNormal];
}

- (void)handleLoginTapped {
    [self.view endEditing:YES];

    NSString *username = [self.usernameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *password = self.passwordField.text ?: @"";

    if (username.length == 0) {
        [self showError:@"请输入用户名或邮箱"];
        return;
    }
    if (password.length < 6) {
        [self showError:@"密码长度不能少于 6 位"];
        return;
    }

    self.errorLabel.hidden = YES;
    self.loginButton.enabled = NO;
    __weak typeof(self) weakSelf = self;
    [[SPUserService sharedService] loginWithUsername:username password:password completion:^(SPUserModel * _Nullable user, NSString * _Nullable errorMessage) {
        weakSelf.loginButton.enabled = YES;
        if (errorMessage || !user) {
            [weakSelf showError:(errorMessage ?: @"登录失败")];
            return;
        }
        if (weakSelf.onLoginSuccess) {
            weakSelf.onLoginSuccess(user.nickname.length > 0 ? user.nickname : user.username);
        }
    }];
}

- (void)handleRegisterTapped {
    [self.view endEditing:YES];
    if (self.onTapRegister) {
        self.onTapRegister();
    }
}

- (void)showError:(NSString *)message {
    self.errorLabel.text = message;
    self.errorLabel.hidden = NO;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self.view endEditing:YES];
}

/// 黑夜/白天切换时，CALayer.borderColor 是 CGColor 不会自动变色，需要在此重新解析
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        self.registerButton.layer.borderColor = [UIColor separatorColor].CGColor;
    }
}

#pragma mark - UITextFieldDelegate

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (textField == self.usernameField) {
        [self.passwordField becomeFirstResponder];
    } else if (textField == self.passwordField) {
        [self handleLoginTapped];
    }
    return YES;
}

@end
