//
//  SPPremiumViewController.m
//  Spotify_MusicPlayer
//

#import "SPPremiumViewController.h"
#import "SPConstants.h"
#import "SPToastView.h"
#import <Masonry/Masonry.h>

@implementation SPPremiumViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    [self setupUI];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:animated];
}

- (void)setupUI {
    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.showsVerticalScrollIndicator = NO;
    scroll.contentInset = UIEdgeInsetsMake(0, 0, 145.0, 0);
    [self.view addSubview:scroll];
    [scroll mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.view);
    }];

    UIView *content = [[UIView alloc] init];
    [scroll addSubview:content];
    [content mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(scroll);
        make.width.equalTo(scroll);
    }];

    // Hero 卡片
    UIView *hero = [[UIView alloc] init];
    hero.backgroundColor = [UIColor colorWithRed:18.0/255.0 green:92.0/255.0 blue:52.0/255.0 alpha:1.0];
    hero.layer.cornerRadius = 16.0;
    [content addSubview:hero];

    UILabel *badge = [[UILabel alloc] init];
    badge.text = @"SPOTIFY PREMIUM";
    badge.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightBold];
    badge.textColor = SPBrandGreenColor();
    [hero addSubview:badge];

    UILabel *heroTitle = [[UILabel alloc] init];
    heroTitle.text = @"畅享无广告音乐，\n随时随地离线收听。";
    heroTitle.font = [UIFont systemFontOfSize:26.0 weight:UIFontWeightBold];
    heroTitle.textColor = [UIColor whiteColor];
    heroTitle.numberOfLines = 0;
    [hero addSubview:heroTitle];

    UIButton *tryBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    tryBtn.backgroundColor = [UIColor whiteColor];
    [tryBtn setTitle:@"免费试用 Premium 1 个月" forState:UIControlStateNormal];
    [tryBtn setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    tryBtn.titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightBold];
    tryBtn.layer.cornerRadius = 24.0;
    [tryBtn addTarget:self action:@selector(handlePlanTapped) forControlEvents:UIControlEventTouchUpInside];
    [hero addSubview:tryBtn];

    [hero mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(content).offset(64.0);
        make.left.equalTo(content).offset(SPPageHorizontalMargin);
        make.right.equalTo(content).offset(-SPPageHorizontalMargin);
    }];

    [badge mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.equalTo(hero).offset(20.0);
    }];

    [heroTitle mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(badge.mas_bottom).offset(10.0);
        make.left.equalTo(hero).offset(20.0);
        make.right.equalTo(hero).offset(-20.0);
    }];

    [tryBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(heroTitle.mas_bottom).offset(20.0);
        make.left.equalTo(hero).offset(20.0);
        make.right.equalTo(hero).offset(-20.0);
        make.height.mas_equalTo(48.0);
        make.bottom.equalTo(hero).offset(-20.0);
    }];

    UIStackView *plansStack = [[UIStackView alloc] init];
    plansStack.axis = UILayoutConstraintAxisVertical;
    plansStack.spacing = 14.0;
    [content addSubview:plansStack];

    [plansStack addArrangedSubview:[self buildPlanCardWithTitle:@"Premium 个人方案"
                                                          price:@"$11.99 / 月"
                                                          desc:@"• 无广告干扰畅听全部曲库\n• 下载音乐离线播放\n• 320kbps 高解析度音质"
                                                    accentColor:[UIColor colorWithRed:255.0/255.0 green:180.0/255.0 blue:200.0/255.0 alpha:1.0]]];
    [plansStack addArrangedSubview:[self buildPlanCardWithTitle:@"Premium 双人方案"
                                                          price:@"$16.99 / 月"
                                                          desc:@"• 2 个独立 Premium 账号\n• 随时取消，无合约绑定"
                                                    accentColor:[UIColor colorWithRed:255.0/255.0 green:200.0/255.0 blue:100.0/255.0 alpha:1.0]]];
    [plansStack addArrangedSubview:[self buildPlanCardWithTitle:@"Premium 家庭方案"
                                                          price:@"$19.99 / 月"
                                                          desc:@"• 最多支持 6 个独立账号\n• 专属 Spotify Kids 音乐体验"
                                                    accentColor:[UIColor colorWithRed:165.0/255.0 green:187.0/255.0 blue:209.0/255.0 alpha:1.0]]];

    [plansStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(hero.mas_bottom).offset(22.0);
        make.left.equalTo(content).offset(SPPageHorizontalMargin);
        make.right.equalTo(content).offset(-SPPageHorizontalMargin);
        make.bottom.equalTo(content).offset(-24.0);
    }];
}

- (UIView *)buildPlanCardWithTitle:(NSString *)title price:(NSString *)price desc:(NSString *)desc accentColor:(UIColor *)accent {
    UIView *card = [[UIView alloc] init];
    card.backgroundColor = [UIColor secondarySystemBackgroundColor];
    card.layer.cornerRadius = 14.0;

    UILabel *tLabel = [[UILabel alloc] init];
    tLabel.text = title;
    tLabel.font = [UIFont systemFontOfSize:19.0 weight:UIFontWeightBold];
    tLabel.textColor = accent;
    [card addSubview:tLabel];

    UILabel *pLabel = [[UILabel alloc] init];
    pLabel.text = price;
    pLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightSemibold];
    pLabel.textColor = [UIColor labelColor];
    [card addSubview:pLabel];

    UILabel *dLabel = [[UILabel alloc] init];
    dLabel.text = desc;
    dLabel.font = [UIFont systemFontOfSize:13.5];
    dLabel.textColor = [UIColor secondaryLabelColor];
    dLabel.numberOfLines = 0;
    [card addSubview:dLabel];

    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.backgroundColor = accent;
    [btn setTitle:@"了解方案" forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightBold];
    btn.layer.cornerRadius = 20.0;
    [btn addTarget:self action:@selector(handlePlanTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:btn];

    [tLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.equalTo(card).offset(18.0);
    }];
    [pLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(tLabel);
        make.right.equalTo(card).offset(-18.0);
    }];
    [dLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(tLabel.mas_bottom).offset(10.0);
        make.left.equalTo(card).offset(18.0);
        make.right.equalTo(card).offset(-18.0);
    }];
    [btn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(dLabel.mas_bottom).offset(14.0);
        make.left.equalTo(card).offset(18.0);
        make.right.equalTo(card).offset(-18.0);
        make.height.mas_equalTo(40.0);
        make.bottom.equalTo(card).offset(-16.0);
    }];
    return card;
}

- (void)handlePlanTapped {
    [SPToastView showMessage:@"当前为本地演示版，全部播放与离线功能均已免费开放"];
}

@end
