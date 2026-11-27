//
//  SPRegisterViewController.m
//  Spotify_MusicPlayer
//
//  Spotify 原版风格注册页（与登录页统一的左对齐字段标签 + 绿色胶囊提交按钮）。
//

#import "SPRegisterViewController.h"
#import "SPConstants.h"
#import "SPUserService.h"
#import <Masonry/Masonry.h>

@interface SPRegisterViewController () <UITextFieldDelegate>

@property (nonatomic, strong) UITextField *nicknameField;
@property (nonatomic, strong) UITextField *usernameField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UITextField *confirmPasswordField;
@property (nonatomic, strong) UILabel *errorLabel;

@end

@implementation SPRegisterViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"创建账号";
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    [self setupUI];
}

#pragma mark - UI 搭建

- (void)setupUI {
    UILabel *nickLabel = [self buildFieldTitleLabel:@"你的昵称"];
    UILabel *userLabel = [self buildFieldTitleLabel:@"用户名"];
    UILabel *pwdLabel  = [self buildFieldTitleLabel:@"创建密码"];
    UILabel *cfmLabel  = [self buildFieldTitleLabel:@"确认密码"];

    self.nicknameField = [self buildInputFieldWithPlaceholder:@"展示在个人主页的昵称"
                                                       secure:NO
                                                returnKeyType:UIReturnKeyNext];
    self.usernameField = [self buildInputFieldWithPlaceholder:@"用于登录的用户名"
                                                       secure:NO
                                                returnKeyType:UIReturnKeyNext];
    self.passwordField = [self buildInputFieldWithPlaceholder:@"至少 6 位字符"
                                                       secure:YES
                                                returnKeyType:UIReturnKeyNext];
    self.confirmPasswordField = [self buildInputFieldWithPlaceholder:@"再次输入密码"
                                                              secure:YES
                                                       returnKeyType:UIReturnKeyDone];

    for (UIView *v in @[nickLabel, self.nicknameField,
                        userLabel, self.usernameField,
                        pwdLabel,  self.passwordField,
                        cfmLabel,  self.confirmPasswordField]) {
        [self.view addSubview:v];
    }

    self.errorLabel = [[UILabel alloc] init];
    self.errorLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    self.errorLabel.textColor = [UIColor systemRedColor];
    self.errorLabel.numberOfLines = 0;
    self.errorLabel.hidden = YES;
    [self.view addSubview:self.errorLabel];

    UIButton *submitButton = [UIButton buttonWithType:UIButtonTypeSystem];
    submitButton.backgroundColor = SPBrandGreenColor();
    [submitButton setTitle:@"创建并登录" forState:UIControlStateNormal];
    [submitButton setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    submitButton.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightBold];
    submitButton.layer.cornerRadius = 25.0;
    [submitButton addTarget:self
                     action:@selector(handleSubmitTapped)
           forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:submitButton];

    [nickLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(20.0);
        make.left.equalTo(self.view).offset(28.0);
        make.right.equalTo(self.view).offset(-28.0);
    }];

    [self.nicknameField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(nickLabel.mas_bottom).offset(8.0);
        make.left.right.equalTo(nickLabel);
        make.height.mas_equalTo(48.0);
    }];

    [userLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.nicknameField.mas_bottom).offset(18.0);
        make.left.right.equalTo(nickLabel);
    }];

    [self.usernameField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(userLabel.mas_bottom).offset(8.0);
        make.left.right.height.equalTo(self.nicknameField);
    }];

    [pwdLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.usernameField.mas_bottom).offset(18.0);
        make.left.right.equalTo(nickLabel);
    }];

    [self.passwordField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(pwdLabel.mas_bottom).offset(8.0);
        make.left.right.height.equalTo(self.nicknameField);
    }];

    [cfmLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.passwordField.mas_bottom).offset(18.0);
        make.left.right.equalTo(nickLabel);
    }];

    [self.confirmPasswordField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(cfmLabel.mas_bottom).offset(8.0);
        make.left.right.height.equalTo(self.nicknameField);
    }];

    [self.errorLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.confirmPasswordField.mas_bottom).offset(10.0);
        make.left.right.equalTo(nickLabel);
    }];

    [submitButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.errorLabel.mas_bottom).offset(24.0);
        make.left.right.equalTo(nickLabel);
        make.height.mas_equalTo(50.0);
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

#pragma mark - 表单校验与提交

- (void)handleSubmitTapped {
    [self.view endEditing:YES];

    NSString *nickname = [self.nicknameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *username = [self.usernameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *password = self.passwordField.text ?: @"";
    NSString *confirm  = self.confirmPasswordField.text ?: @"";

    if (nickname.length == 0 || username.length == 0) {
        [self showError:@"昵称和用户名不能为空"];
        return;
    }
    if (password.length < 6) {
        [self showError:@"密码长度不能少于 6 位"];
        return;
    }
    if (![password isEqualToString:confirm]) {
        [self showError:@"两次输入的密码不一致"];
        return;
    }

    self.errorLabel.hidden = YES;
    __weak typeof(self) weakSelf = self;
    [[SPUserService sharedService] registerWithNickname:nickname username:username password:password completion:^(SPUserModel * _Nullable user, NSString * _Nullable errorMessage) {
        if (errorMessage || !user) {
            [weakSelf showError:(errorMessage ?: @"注册失败")];
            return;
        }
        if (weakSelf.onRegisterSuccess) {
            weakSelf.onRegisterSuccess(user.nickname.length > 0 ? user.nickname : user.username);
        }
    }];
}

- (void)showError:(NSString *)message {
    self.errorLabel.text = message;
    self.errorLabel.hidden = NO;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self.view endEditing:YES];
}

#pragma mark - UITextFieldDelegate

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (textField == self.nicknameField) {
        [self.usernameField becomeFirstResponder];
    } else if (textField == self.usernameField) {
        [self.passwordField becomeFirstResponder];
    } else if (textField == self.passwordField) {
        [self.confirmPasswordField becomeFirstResponder];
    } else if (textField == self.confirmPasswordField) {
        [self handleSubmitTapped];
    }
    return YES;
}

@end
