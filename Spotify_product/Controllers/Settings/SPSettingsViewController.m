//
//  SPSettingsViewController.m
//  Spotify_MusicPlayer
//

#import "SPSettingsViewController.h"
#import "SPThemeManager.h"
#import "SPNetworkManager.h"
#import "SPMusicService.h"
#import "SPDatabaseManager.h"
#import "SPUserService.h"
#import "SPConstants.h"
#import "SPToastView.h"
#import <SDWebImage/SDWebImage.h>
#import <Masonry/Masonry.h>

@interface SPSettingsViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, copy) NSString *cacheSizeText;
@end

@implementation SPSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"设置和隐私";
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.cacheSizeText = @"计算中...";

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.tableView.contentInset = UIEdgeInsetsMake(0, 0, 145.0, 0);
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.view addSubview:self.tableView];
    [self.tableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.view);
    }];

    [self refreshCacheSize];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
}

- (void)refreshCacheSize {
    __weak typeof(self) weakSelf = self;
    [[SDImageCache sharedImageCache] calculateSizeWithCompletionBlock:^(NSUInteger fileCount, NSUInteger totalSize) {
        double mb = totalSize / (1024.0 * 1024.0);
        weakSelf.cacheSizeText = [NSString stringWithFormat:@"%.1f MB", mb];
        [weakSelf.tableView reloadData];
    }];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 2;
    if (section == 1) return 3;
    return 1;
}

- (nullable NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"外观与数据源";
    if (section == 1) return @"存储与隐私";
    return @"账号";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    if (indexPath.section == 0) {
        if (indexPath.row == 0) {
            cell.textLabel.text = @"黑夜模式";
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            UISwitch *sw = [[UISwitch alloc] init];
            sw.onTintColor = SPBrandGreenColor();
            sw.on = [SPThemeManager sharedManager].isDarkMode;
            [sw addTarget:self action:@selector(handleThemeToggle:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
        } else {
            cell.textLabel.text = @"本地音乐服务";
            BOOL ok = [SPNetworkManager sharedManager].isLocalServerAvailable;
            cell.detailTextLabel.text = ok ? @"已连接 (Netease)" : @"未连接 (iTunes 兜底)";
            cell.detailTextLabel.textColor = ok ? SPBrandGreenColor() : [UIColor systemOrangeColor];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
        }
    } else if (indexPath.section == 1) {
        if (indexPath.row == 0) {
            cell.textLabel.text = @"清除封面与音频链接缓存";
            cell.detailTextLabel.text = self.cacheSizeText;
        } else if (indexPath.row == 1) {
            cell.textLabel.text = @"清空搜索历史";
        } else {
            cell.textLabel.text = @"清空最近播放记录";
        }
    } else {
        cell.textLabel.text = @"退出登录";
        cell.textLabel.textColor = [UIColor systemRedColor];
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";

    if (indexPath.section == 1) {
        if (indexPath.row == 0) {
            [[SPMusicService sharedService] clearAudioURLCache];
            __weak typeof(self) weakSelf = self;
            [[SDImageCache sharedImageCache] clearDiskOnCompletion:^{
                [weakSelf refreshCacheSize];
                [SPToastView showMessage:@"缓存已清理"];
            }];
        } else if (indexPath.row == 1) {
            [[SPDatabaseManager sharedManager] clearSearchHistoryForUserId:uid completion:^{
                [SPToastView showMessage:@"已清空搜索历史"];
            }];
        } else {
            [[SPDatabaseManager sharedManager] clearPlayHistoryForUserId:uid completion:^{
                [SPToastView showMessage:@"已清空最近播放记录"];
            }];
        }
    } else if (indexPath.section == 2) {
        if (self.onLogout) {
            self.onLogout();
        }
    }
}

- (void)handleThemeToggle:(UISwitch *)sw {
    if (sw.isOn != [SPThemeManager sharedManager].isDarkMode) {
        [[SPThemeManager sharedManager] toggleTheme];
    }
}

@end
