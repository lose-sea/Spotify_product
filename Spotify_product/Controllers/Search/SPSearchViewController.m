//
//  SPSearchViewController.m
//  Spotify_MusicPlayer
//
//  Spotify 完整成品搜索页：
//  - 浏览态：头像 + 「搜索」大标题 + 纯白搜索触发条 + 彩色倾斜封面分类网格 + 发现新内容
//  - 输入态：300ms 防抖联网搜索（网易云主 + iTunes 兜底）+ 歌曲/专辑/艺人/歌单 4 分类 Tab
//  - 真实 WCDB 搜索历史持久化 + 点击歌曲直接播放 / 点击专辑艺人歌单进详情页
//

#import "SPSearchViewController.h"
#import "SPSearchCells.h"
#import "SPHomeCells.h"
#import "SPSongRowCell.h"
#import "SPSearchService.h"
#import "SPMusicService.h"
#import "SPDatabaseManager.h"
#import "SPUserService.h"
#import "SPMusicPlayerManager.h"
#import "SPDownloadManager.h"
#import "SPMediaDetailViewController.h"
#import "UIImageView+SPCover.h"
#import "SPConstants.h"
#import "SPToastView.h"
#import <Masonry/Masonry.h>

static NSString * const kCatCellID      = @"SPBrowseCategoryCell";
static NSString * const kDiscoverCellID = @"SPDiscoverVerticalCell";
static NSString * const kSearchHeaderID = @"SPHomeSectionHeaderView";
static NSString * const kHistoryRowID   = @"SPSearchHistoryRowCell";
static NSString * const kSongRowID      = @"SPSongRowCell";

@interface SPSearchViewController () <UICollectionViewDataSource, UICollectionViewDelegate, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>

@property (nonatomic, copy) NSString *username;

// 浏览态视图
@property (nonatomic, strong) UIView *browseHeaderView;
@property (nonatomic, strong) UIButton *avatarButton;
@property (nonatomic, strong) UIControl *searchTriggerBar;
@property (nonatomic, strong) UICollectionView *browseCollectionView;

// 输入态覆盖视图
@property (nonatomic, strong) UIView *activeSearchContainer;
@property (nonatomic, strong) UITextField *searchTextField;
@property (nonatomic, strong) UISegmentedControl *categorySegment;
@property (nonatomic, strong) UILabel *sourceHintLabel;
@property (nonatomic, strong) UIActivityIndicatorView *loadingIndicator;
@property (nonatomic, strong) UITableView *resultsTableView;

// 分类与实时结果数据
@property (nonatomic, copy) NSArray<SPBrowseCategoryItem *> *topCategories;
@property (nonatomic, copy) NSArray<SPBrowseCategoryItem *> *discoverTags;
@property (nonatomic, copy) NSArray<SPBrowseCategoryItem *> *allCategories;
@property (nonatomic, copy) NSArray<SPSearchHistoryModel *> *searchHistory;
@property (nonatomic, strong, nullable) SPSearchResultBundle *currentBundle;
@property (nonatomic, strong, nullable) NSTimer *debounceTimer;
@property (nonatomic, assign) BOOL isSearchingResultsMode;

@end

@implementation SPSearchViewController

- (instancetype)initWithUsername:(NSString *)username {
    self = [super init];
    if (self) {
        _username = [username copy] ?: @"lose_sea";
        _searchHistory = @[];
    }
    return self;
}

- (void)dealloc {
    [self.debounceTimer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    [self setupBrowseCategories];
    [self setupBrowseUI];
    [self setupActiveSearchUI];
    [self loadSearchHistory];
    [self loadBrowseCoverImages];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadResultsTable) name:SPPlayerSongDidChangeNotification object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:animated];
    [self refreshAvatarInitial];
}

- (void)refreshAvatarInitial {
    SPUserModel *u = [SPUserService sharedService].currentUser;
    NSString *name = u.nickname.length > 0 ? u.nickname : (u.username.length > 0 ? u.username : self.username);
    NSString *initial = name.length > 0 ? [[name substringToIndex:1] uppercaseString] : @"L";
    [self.avatarButton setTitle:initial forState:UIControlStateNormal];
}

- (void)reloadResultsTable {
    [self.resultsTableView reloadData];
}

#pragma mark - 分类数据

- (void)setupBrowseCategories {
    self.topCategories = @[
        [SPBrowseCategoryItem itemWithTitle:@"华语流行" cardColor:0xDC148C accent:0x6ED4D8 symbol:@"music.note"],
        [SPBrowseCategoryItem itemWithTitle:@"粤语经典" cardColor:0x006450 accent:0x1E2630 symbol:@"mic.fill"],
        [SPBrowseCategoryItem itemWithTitle:@"欧美热歌" cardColor:0x2E41B8 accent:0x82F3DF symbol:@"globe"],
        [SPBrowseCategoryItem itemWithTitle:@"周杰伦" cardColor:0x8400E7 accent:0xE882FF symbol:@"sparkles"],
        [SPBrowseCategoryItem itemWithTitle:@"陈奕迅" cardColor:0x8D67AB accent:0xD6C2E8 symbol:@"heart.fill"],
        [SPBrowseCategoryItem itemWithTitle:@"林俊杰" cardColor:0xC93B2B accent:0x5A140D symbol:@"flame.fill"],
    ];

    self.discoverTags = @[
        [SPBrowseCategoryItem itemWithTitle:@"薛之谦" cardColor:0x4DA6D6 accent:0x1E5E4F symbol:@"sun.max.fill"],
        [SPBrowseCategoryItem itemWithTitle:@"邓紫棋" cardColor:0x8E9E95 accent:0x2B332F symbol:@"star.fill"],
        [SPBrowseCategoryItem itemWithTitle:@"民谣" cardColor:0xA67B5B accent:0x2E1D12 symbol:@"guitars.fill"],
    ];

    self.allCategories = @[
        [SPBrowseCategoryItem itemWithTitle:@"即将发布的新歌" cardColor:0x0B7A5C accent:0xC6E567 symbol:@"flame.fill"],
        [SPBrowseCategoryItem itemWithTitle:@"新歌热播" cardColor:0x608108 accent:0xB8936A symbol:@"moon.stars.fill"],
        [SPBrowseCategoryItem itemWithTitle:@"排行榜" cardColor:0x7B5EA7 accent:0x2D1B4E symbol:@"bolt.fill"],
        [SPBrowseCategoryItem itemWithTitle:@"华语流行" cardColor:0x1E6B7B accent:0x9FE2BF symbol:@"pianokeys"],
    ];
}

- (void)loadBrowseCoverImages {
    __weak typeof(self) weakSelf = self;
    [[SPMusicService sharedService] fetchPersonalizedPlaylistsWithLimit:12 completion:^(NSArray<SPPlaylistModel *> *playlists, SPDataSourceType source, NSError * _Nullable error) {
        if (playlists.count == 0) return;
        for (NSUInteger i = 0; i < weakSelf.topCategories.count; i++) {
            weakSelf.topCategories[i].coverURL = playlists[i % playlists.count].coverURL;
        }
        for (NSUInteger i = 0; i < weakSelf.allCategories.count; i++) {
            weakSelf.allCategories[i].coverURL = playlists[(i + 6) % playlists.count].coverURL;
        }
        [weakSelf.browseCollectionView reloadData];
    }];
    [[SPMusicService sharedService] fetchTopArtistsWithLimit:6 completion:^(NSArray<SPArtistModel *> *artists, SPDataSourceType source, NSError * _Nullable error) {
        if (artists.count == 0) return;
        for (NSUInteger i = 0; i < weakSelf.discoverTags.count; i++) {
            SPArtistModel *ar = artists[i % artists.count];
            weakSelf.discoverTags[i].coverURL = ar.avatarURL;
            weakSelf.discoverTags[i].title = [NSString stringWithFormat:@"#%@", ar.name];
        }
        [weakSelf.browseCollectionView reloadData];
    }];
}

#pragma mark - 浏览态 UI

- (void)setupBrowseUI {
    self.browseHeaderView = [[UIView alloc] init];
    self.browseHeaderView.backgroundColor = [UIColor systemBackgroundColor];
    [self.view addSubview:self.browseHeaderView];

    UIButton *avatarBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.avatarButton = avatarBtn;
    avatarBtn.backgroundColor = [UIColor colorWithRed:200.0 / 255.0 green:122.0 / 255.0 blue:77.0 / 255.0 alpha:1.0];
    [avatarBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    avatarBtn.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightBold];
    avatarBtn.layer.cornerRadius = 17.0;
    [avatarBtn addTarget:self action:@selector(handleAvatarTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.browseHeaderView addSubview:avatarBtn];
    [self refreshAvatarInitial];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = @"搜索";
    titleLabel.font = [UIFont systemFontOfSize:24.0 weight:UIFontWeightBold];
    titleLabel.textColor = [UIColor labelColor];
    [self.browseHeaderView addSubview:titleLabel];

    self.searchTriggerBar = [[UIControl alloc] init];
    self.searchTriggerBar.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull trait) {
        return trait.userInterfaceStyle == UIUserInterfaceStyleLight
            ? [UIColor secondarySystemBackgroundColor]
            : [UIColor whiteColor];
    }];
    self.searchTriggerBar.layer.cornerRadius = 6.0;
    [self.searchTriggerBar addTarget:self action:@selector(enterActiveSearchMode) forControlEvents:UIControlEventTouchUpInside];
    [self.browseHeaderView addSubview:self.searchTriggerBar];

    UIImageView *searchIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"magnifyingglass"]];
    searchIcon.tintColor = [UIColor colorWithWhite:0.12 alpha:1.0];
    [self.searchTriggerBar addSubview:searchIcon];

    UILabel *placeholderLabel = [[UILabel alloc] init];
    placeholderLabel.text = @"想听什么？";
    placeholderLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
    placeholderLabel.textColor = [UIColor colorWithWhite:0.22 alpha:1.0];
    [self.searchTriggerBar addSubview:placeholderLabel];

    UICollectionViewCompositionalLayout *layout = [self buildBrowseLayout];
    self.browseCollectionView = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    self.browseCollectionView.backgroundColor = [UIColor systemBackgroundColor];
    self.browseCollectionView.showsVerticalScrollIndicator = NO;
    self.browseCollectionView.dataSource = self;
    self.browseCollectionView.delegate = self;
    self.browseCollectionView.contentInset = UIEdgeInsetsMake(8.0, 0, 145.0, 0);

    [self.browseCollectionView registerClass:[SPBrowseCategoryCell class] forCellWithReuseIdentifier:kCatCellID];
    [self.browseCollectionView registerClass:[SPDiscoverVerticalCell class] forCellWithReuseIdentifier:kDiscoverCellID];
    [self.browseCollectionView registerClass:[SPHomeSectionHeaderView class]
                  forSupplementaryViewOfKind:UICollectionElementKindSectionHeader
                         withReuseIdentifier:kSearchHeaderID];
    [self.view addSubview:self.browseCollectionView];

    [self.browseHeaderView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop);
        make.left.right.equalTo(self.view);
    }];
    [avatarBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.browseHeaderView).offset(10.0);
        make.left.equalTo(self.browseHeaderView).offset(SPPageHorizontalMargin);
        make.width.height.mas_equalTo(34.0);
    }];
    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatarBtn.mas_right).offset(12.0);
        make.centerY.equalTo(avatarBtn);
    }];
    [self.searchTriggerBar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(avatarBtn.mas_bottom).offset(16.0);
        make.left.equalTo(self.browseHeaderView).offset(SPPageHorizontalMargin);
        make.right.equalTo(self.browseHeaderView).offset(-SPPageHorizontalMargin);
        make.height.mas_equalTo(46.0);
        make.bottom.equalTo(self.browseHeaderView).offset(-8.0);
    }];
    [searchIcon mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.searchTriggerBar).offset(14.0);
        make.centerY.equalTo(self.searchTriggerBar);
        make.width.height.mas_equalTo(20.0);
    }];
    [placeholderLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(searchIcon.mas_right).offset(10.0);
        make.centerY.equalTo(self.searchTriggerBar);
    }];
    [self.browseCollectionView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.browseHeaderView.mas_bottom);
        make.left.right.bottom.equalTo(self.view);
    }];
}

- (UICollectionViewCompositionalLayout *)buildBrowseLayout {
    return [[UICollectionViewCompositionalLayout alloc] initWithSectionProvider:^NSCollectionLayoutSection * _Nullable(NSInteger sectionIndex, id<NSCollectionLayoutEnvironment> env) {
        if (sectionIndex == 1) {
            NSCollectionLayoutSize *itemSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension absoluteDimension:126.0]
                                                                              heightDimension:[NSCollectionLayoutDimension absoluteDimension:196.0]];
            NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:itemSize];
            NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:itemSize subitems:@[item]];
            NSCollectionLayoutSection *sec = [NSCollectionLayoutSection sectionWithGroup:group];
            sec.orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous;
            sec.interGroupSpacing = 12.0;
            sec.contentInsets = NSDirectionalEdgeInsetsMake(4.0, SPPageHorizontalMargin, 18.0, SPPageHorizontalMargin);
            NSCollectionLayoutSize *headerSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0]
                                                                                heightDimension:[NSCollectionLayoutDimension absoluteDimension:42.0]];
            sec.boundarySupplementaryItems = @[[NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:headerSize elementKind:UICollectionElementKindSectionHeader alignment:NSRectAlignmentTop]];
            return sec;
        }
        NSCollectionLayoutSize *itemSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:0.5]
                                                                          heightDimension:[NSCollectionLayoutDimension absoluteDimension:88.0]];
        NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:itemSize];
        NSCollectionLayoutSize *groupSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0]
                                                                           heightDimension:[NSCollectionLayoutDimension absoluteDimension:88.0]];
        NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:groupSize subitem:item count:2];
        group.interItemSpacing = [NSCollectionLayoutSpacing fixedSpacing:12.0];
        NSCollectionLayoutSection *sec = [NSCollectionLayoutSection sectionWithGroup:group];
        sec.interGroupSpacing = 12.0;
        sec.contentInsets = NSDirectionalEdgeInsetsMake(8.0, SPPageHorizontalMargin, 18.0, SPPageHorizontalMargin);
        if (sectionIndex == 2) {
            NSCollectionLayoutSize *headerSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0]
                                                                                heightDimension:[NSCollectionLayoutDimension absoluteDimension:42.0]];
            sec.boundarySupplementaryItems = @[[NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:headerSize elementKind:UICollectionElementKindSectionHeader alignment:NSRectAlignmentTop]];
        }
        return sec;
    }];
}

#pragma mark - 搜索输入态 UI

- (void)setupActiveSearchUI {
    self.activeSearchContainer = [[UIView alloc] init];
    self.activeSearchContainer.backgroundColor = [UIColor systemBackgroundColor];
    self.activeSearchContainer.hidden = YES;
    self.activeSearchContainer.alpha = 0.0;
    [self.view addSubview:self.activeSearchContainer];

    UIView *topBar = [[UIView alloc] init];
    topBar.backgroundColor = [UIColor secondarySystemBackgroundColor];
    [self.activeSearchContainer addSubview:topBar];

    UIButton *backBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [backBtn setImage:[UIImage systemImageNamed:@"arrow.left"] forState:UIControlStateNormal];
    backBtn.tintColor = [UIColor labelColor];
    [backBtn addTarget:self action:@selector(exitActiveSearchMode) forControlEvents:UIControlEventTouchUpInside];
    [topBar addSubview:backBtn];

    self.searchTextField = [[UITextField alloc] init];
    self.searchTextField.backgroundColor = [UIColor tertiarySystemBackgroundColor];
    self.searchTextField.textColor = [UIColor labelColor];
    self.searchTextField.font = [UIFont systemFontOfSize:15.5];
    self.searchTextField.layer.cornerRadius = 18.0;
    self.searchTextField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.searchTextField.returnKeyType = UIReturnKeySearch;
    self.searchTextField.delegate = self;
    self.searchTextField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"搜索歌曲、艺人、专辑或歌单"
                                                                                 attributes:@{NSForegroundColorAttributeName: [UIColor secondaryLabelColor]}];
    self.searchTextField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14.0, 1.0)];
    self.searchTextField.leftViewMode = UITextFieldViewModeAlways;
    [self.searchTextField addTarget:self action:@selector(handleSearchTextChanged:) forControlEvents:UIControlEventEditingChanged];
    [topBar addSubview:self.searchTextField];

    self.categorySegment = [[UISegmentedControl alloc] initWithItems:@[@"歌曲", @"专辑", @"艺人", @"歌单"]];
    self.categorySegment.selectedSegmentIndex = 0;
    self.categorySegment.selectedSegmentTintColor = SPBrandGreenColor();
    [self.categorySegment addTarget:self action:@selector(handleCategoryChanged) forControlEvents:UIControlEventValueChanged];
    [self.activeSearchContainer addSubview:self.categorySegment];

    self.sourceHintLabel = [[UILabel alloc] init];
    self.sourceHintLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightMedium];
    self.sourceHintLabel.textColor = [UIColor secondaryLabelColor];
    self.sourceHintLabel.text = @"最近搜索";
    [self.activeSearchContainer addSubview:self.sourceHintLabel];

    self.loadingIndicator = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.loadingIndicator.hidesWhenStopped = YES;
    [self.activeSearchContainer addSubview:self.loadingIndicator];

    self.resultsTableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.resultsTableView.backgroundColor = [UIColor systemBackgroundColor];
    self.resultsTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.resultsTableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    self.resultsTableView.rowHeight = 64.0;
    self.resultsTableView.contentInset = UIEdgeInsetsMake(0, 0, 145.0, 0);
    self.resultsTableView.dataSource = self;
    self.resultsTableView.delegate = self;
    [self.resultsTableView registerClass:[SPSearchHistoryRowCell class] forCellReuseIdentifier:kHistoryRowID];
    [self.resultsTableView registerClass:[SPSongRowCell class] forCellReuseIdentifier:kSongRowID];
    [self.resultsTableView registerClass:[SPSearchEntityRowCell class] forCellReuseIdentifier:@"EntityCell"];
    [self.activeSearchContainer addSubview:self.resultsTableView];

    [self.activeSearchContainer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.view);
    }];
    [topBar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self.activeSearchContainer);
        make.bottom.equalTo(self.activeSearchContainer.mas_safeAreaLayoutGuideTop).offset(56.0);
    }];
    [backBtn mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(topBar).offset(8.0);
        make.bottom.equalTo(topBar).offset(-10.0);
        make.width.height.mas_equalTo(36.0);
    }];
    [self.searchTextField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(backBtn.mas_right).offset(6.0);
        make.right.equalTo(topBar).offset(-SPPageHorizontalMargin);
        make.centerY.equalTo(backBtn);
        make.height.mas_equalTo(36.0);
    }];
    [self.categorySegment mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(topBar.mas_bottom).offset(10.0);
        make.left.equalTo(self.activeSearchContainer).offset(SPPageHorizontalMargin);
        make.right.equalTo(self.activeSearchContainer).offset(-SPPageHorizontalMargin);
        make.height.mas_equalTo(32.0);
    }];
    [self.sourceHintLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.categorySegment.mas_bottom).offset(10.0);
        make.left.equalTo(self.activeSearchContainer).offset(SPPageHorizontalMargin);
    }];
    [self.loadingIndicator mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(self.sourceHintLabel);
        make.right.equalTo(self.activeSearchContainer).offset(-SPPageHorizontalMargin);
    }];
    [self.resultsTableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.sourceHintLabel.mas_bottom).offset(6.0);
        make.left.right.bottom.equalTo(self.activeSearchContainer);
    }];
}

#pragma mark - 搜索逻辑（300ms 防抖 + WCDB 历史 + 真实联网搜索）

- (void)loadSearchHistory {
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    __weak typeof(self) weakSelf = self;
    [[SPDatabaseManager sharedManager] fetchSearchHistoryForUserId:uid limit:20 completion:^(NSArray<SPSearchHistoryModel *> *items) {
        weakSelf.searchHistory = items;
        if (!weakSelf.isSearchingResultsMode) {
            [weakSelf.resultsTableView reloadData];
        }
    }];
}

- (void)enterActiveSearchMode {
    [self loadSearchHistory];
    self.activeSearchContainer.hidden = NO;
    [UIView animateWithDuration:0.2 animations:^{
        self.activeSearchContainer.alpha = 1.0;
    } completion:^(BOOL finished) {
        [self.searchTextField becomeFirstResponder];
    }];
}

- (void)exitActiveSearchMode {
    [self.debounceTimer invalidate];
    [[SPSearchService sharedService] cancelCurrentSearch];
    [self.searchTextField resignFirstResponder];
    self.searchTextField.text = @"";
    self.isSearchingResultsMode = NO;
    self.currentBundle = nil;
    self.sourceHintLabel.text = @"最近搜索";
    [self.loadingIndicator stopAnimating];
    [self.resultsTableView reloadData];

    [UIView animateWithDuration:0.18 animations:^{
        self.activeSearchContainer.alpha = 0.0;
    } completion:^(BOOL finished) {
        self.activeSearchContainer.hidden = YES;
    }];
}

- (void)handleSearchTextChanged:(UITextField *)textField {
    [self.debounceTimer invalidate];
    NSString *kw = [textField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (kw.length == 0) {
        [[SPSearchService sharedService] cancelCurrentSearch];
        self.isSearchingResultsMode = NO;
        self.currentBundle = nil;
        self.sourceHintLabel.text = @"最近搜索";
        [self.loadingIndicator stopAnimating];
        [self loadSearchHistory];
        [self.resultsTableView reloadData];
        return;
    }

    self.debounceTimer = [NSTimer scheduledTimerWithTimeInterval:0.30 target:self selector:@selector(executeSearch) userInfo:nil repeats:NO];
}

- (void)handleCategoryChanged {
    if (self.isSearchingResultsMode) {
        [self executeSearch];
    }
}

- (void)executeSearch {
    NSString *kw = [self.searchTextField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (kw.length == 0) return;

    self.isSearchingResultsMode = YES;
    [self.loadingIndicator startAnimating];
    self.sourceHintLabel.text = [NSString stringWithFormat:@"正在搜索「%@」...", kw];

    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    [[SPDatabaseManager sharedManager] saveSearchKeyword:kw forUserId:uid];

    SPSearchCategoryType cat = (SPSearchCategoryType)self.categorySegment.selectedSegmentIndex;
    __weak typeof(self) weakSelf = self;
    [[SPSearchService sharedService] searchKeyword:kw category:cat completion:^(SPSearchResultBundle * _Nullable bundle, NSError * _Nullable error) {
        [weakSelf.loadingIndicator stopAnimating];
        if (error || !bundle) {
            weakSelf.currentBundle = nil;
            weakSelf.sourceHintLabel.text = @"网络异常，请检查网络连接后重试";
            [weakSelf.resultsTableView reloadData];
            return;
        }
        weakSelf.currentBundle = bundle;
        NSString *srcText = (bundle.source == SPDataSourceTypeNetease) ? @"来源：本地网易云音乐" : @"来源：iTunes 30s 试听（本地服务未连接）";
        weakSelf.sourceHintLabel.text = srcText;
        [weakSelf.resultsTableView reloadData];
    }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self.debounceTimer invalidate];
    [self executeSearch];
    return YES;
}

#pragma mark - UICollectionViewDataSource & Delegate

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView { return 3; }

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    if (section == 0) return self.topCategories.count;
    if (section == 1) return self.discoverTags.count;
    return self.allCategories.count;
}

- (__kindof UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 1) {
        SPDiscoverVerticalCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kDiscoverCellID forIndexPath:indexPath];
        [cell configureWithItem:self.discoverTags[indexPath.item]];
        return cell;
    }
    SPBrowseCategoryCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:kCatCellID forIndexPath:indexPath];
    SPBrowseCategoryItem *item = (indexPath.section == 0) ? self.topCategories[indexPath.item] : self.allCategories[indexPath.item];
    [cell configureWithItem:item];
    return cell;
}

- (UICollectionReusableView *)collectionView:(UICollectionView *)collectionView viewForSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath {
    SPHomeSectionHeaderView *header = [collectionView dequeueReusableSupplementaryViewOfKind:kind withReuseIdentifier:kSearchHeaderID forIndexPath:indexPath];
    [header configureWithTitle:(indexPath.section == 1 ? @"热门艺人" : @"浏览全部") actionText:nil];
    return header;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSString *name = @"";
    if (indexPath.section == 0) name = self.topCategories[indexPath.item].title;
    else if (indexPath.section == 1) name = self.discoverTags[indexPath.item].title;
    else name = self.allCategories[indexPath.item].title;

    [self enterActiveSearchMode];
    self.searchTextField.text = name;
    [self.searchTextField resignFirstResponder];
    [self executeSearch];
}

#pragma mark - UITableViewDataSource & Delegate

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (!self.isSearchingResultsMode) {
        return self.searchHistory.count;
    }
    switch (self.categorySegment.selectedSegmentIndex) {
        case 0: return self.currentBundle.songs.count;
        case 1: return self.currentBundle.albums.count;
        case 2: return self.currentBundle.artists.count;
        case 3: return self.currentBundle.playlists.count;
        default: return 0;
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (!self.isSearchingResultsMode) {
        SPSearchHistoryRowCell *cell = [tableView dequeueReusableCellWithIdentifier:kHistoryRowID forIndexPath:indexPath];
        SPSearchHistoryModel *h = self.searchHistory[indexPath.row];
        SPSearchRecordItem *rec = [SPSearchRecordItem itemWithTitle:h.keyword subtitle:@"搜索历史" isArtist:NO color:0x2E4A62 badge:@"搜"];
        [cell configureWithItem:rec showDelete:YES];
        __weak typeof(self) weakSelf = self;
        cell.onTapDelete = ^{
            NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
            [[SPDatabaseManager sharedManager] deleteSearchKeyword:h.keyword forUserId:uid completion:^{
                [weakSelf loadSearchHistory];
            }];
        };
        return cell;
    }

    NSInteger seg = self.categorySegment.selectedSegmentIndex;
    if (seg == 0) {
        SPSongRowCell *cell = [tableView dequeueReusableCellWithIdentifier:kSongRowID forIndexPath:indexPath];
        SPSongModel *song = self.currentBundle.songs[indexPath.row];
        BOOL isCurrent = [[SPMusicPlayerManager sharedManager].currentSong.songId isEqualToString:song.songId];
        BOOL isDownloaded = ([[SPDownloadManager sharedManager] localAudioFilePathForSongId:song.songId] != nil);
        [cell configureWithSong:song isPlayingNow:isCurrent isDownloaded:isDownloaded indexLabel:nil];
        __weak typeof(self) weakSelf = self;
        cell.onTapMore = ^{ [weakSelf showSongActions:song]; };
        return cell;
    }

    SPSearchEntityRowCell *cell = [tableView dequeueReusableCellWithIdentifier:@"EntityCell" forIndexPath:indexPath];
    if (seg == 1) {
        SPAlbumModel *al = self.currentBundle.albums[indexPath.row];
        [cell configureWithTitle:al.name subtitle:[NSString stringWithFormat:@"专辑・%@", al.artistName] coverURL:al.coverURL isCircle:NO];
    } else if (seg == 2) {
        SPArtistModel *ar = self.currentBundle.artists[indexPath.row];
        [cell configureWithTitle:ar.name subtitle:@"艺人" coverURL:ar.avatarURL isCircle:YES];
    } else {
        SPPlaylistModel *pl = self.currentBundle.playlists[indexPath.row];
        [cell configureWithTitle:pl.name subtitle:[NSString stringWithFormat:@"歌单・%ld 首", (long)pl.songCount] coverURL:pl.coverURL isCircle:NO];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [self.searchTextField resignFirstResponder];

    if (!self.isSearchingResultsMode) {
        SPSearchHistoryModel *h = self.searchHistory[indexPath.row];
        self.searchTextField.text = h.keyword;
        [self executeSearch];
        return;
    }

    NSInteger seg = self.categorySegment.selectedSegmentIndex;
    if (seg == 0) {
        SPSongModel *song = self.currentBundle.songs[indexPath.row];
        [[SPMusicPlayerManager sharedManager] playSong:song inQueue:self.currentBundle.songs];
    } else if (seg == 1) {
        SPAlbumModel *al = self.currentBundle.albums[indexPath.row];
        [self.navigationController pushViewController:[SPMediaDetailViewController detailWithAlbum:al] animated:YES];
    } else if (seg == 2) {
        SPArtistModel *ar = self.currentBundle.artists[indexPath.row];
        [self.navigationController pushViewController:[SPMediaDetailViewController detailWithArtist:ar] animated:YES];
    } else {
        SPPlaylistModel *pl = self.currentBundle.playlists[indexPath.row];
        [self.navigationController pushViewController:[SPMediaDetailViewController detailWithOnlinePlaylist:pl] animated:YES];
    }
}

- (void)showSongActions:(SPSongModel *)song {
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:song.title message:song.artistName preferredStyle:UIAlertControllerStyleActionSheet];
    NSString *uid = [SPUserService sharedService].currentUser.userId ?: @"user_demo_lose_sea";
    [sheet addAction:[UIAlertAction actionWithTitle:@"下一首播放" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [[SPMusicPlayerManager sharedManager] enqueueNext:song];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"收藏到「我喜欢的歌曲」" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [[SPDatabaseManager sharedManager] saveSong:song];
        [[SPDatabaseManager sharedManager] setFavorite:YES targetType:SPFavoriteTargetTypeSong targetId:song.songId userId:uid completion:nil];
        [SPToastView showMessage:@"已添加到「我喜欢的歌曲」"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"下载离线音频" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [[SPDownloadManager sharedManager] enqueueSong:song];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)handleAvatarTapped {
    if (self.onTapAvatar) self.onTapAvatar();
}

@end
