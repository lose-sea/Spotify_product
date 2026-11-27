//
//  SPUserService.m
//  Spotify_MusicPlayer
//

#import "SPUserService.h"
#import "SPDatabaseManager.h"
#import "SPCryptoHelper.h"
#import "SPKeychainHelper.h"

static NSString * const kSPKeychainUserIdKey = @"sp_current_user_id";

@interface SPUserService ()

@property (nonatomic, strong, readwrite, nullable) SPUserModel *currentUser;

@end

@implementation SPUserService

+ (instancetype)sharedService {
    static SPUserService *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPUserService alloc] init];
    });
    return instance;
}

- (void)seedDefaultDemoUserIfNeededWithCompletion:(nullable void (^)(SPUserModel *demoUser))completion {
    [[SPDatabaseManager sharedManager] fetchUserByUsername:@"lose_sea" completion:^(SPUserModel * _Nullable existing) {
        if (existing) {
            if (completion) completion(existing);
            return;
        }
        SPUserModel *demo = [[SPUserModel alloc] init];
        demo.userId = @"user_demo_lose_sea";
        demo.username = @"lose_sea";
        demo.nickname = @"lose_sea";
        demo.bio = @"热爱华语流行与粤语经典";
        demo.passwordSalt = [SPCryptoHelper generateRandomSalt];
        demo.passwordHash = [SPCryptoHelper sha256HashForPassword:@"123456" salt:demo.passwordSalt];
        demo.createdAt = [[NSDate date] timeIntervalSince1970];
        demo.updatedAt = demo.createdAt;
        [[SPDatabaseManager sharedManager] saveUser:demo completion:^(BOOL success) {
            if (completion) completion(demo);
        }];
    }];
}

- (void)restoreSessionWithCompletion:(void (^)(SPUserModel * _Nullable))completion {
    __weak typeof(self) weakSelf = self;
    [self seedDefaultDemoUserIfNeededWithCompletion:^(SPUserModel *demoUser) {
        NSString *savedUserId = [SPKeychainHelper loadStringForKey:kSPKeychainUserIdKey];
        if (savedUserId.length == 0) {
            if (completion) completion(nil);
            return;
        }
        [[SPDatabaseManager sharedManager] fetchUserById:savedUserId completion:^(SPUserModel * _Nullable user) {
            weakSelf.currentUser = user;
            if (completion) completion(user);
        }];
    }];
}

- (void)ensureDemoSessionWithCompletion:(void (^)(SPUserModel *))completion {
    __weak typeof(self) weakSelf = self;
    [self seedDefaultDemoUserIfNeededWithCompletion:^(SPUserModel *demoUser) {
        weakSelf.currentUser = demoUser;
        [SPKeychainHelper saveString:demoUser.userId forKey:kSPKeychainUserIdKey];
        if (completion) completion(demoUser);
    }];
}

- (void)loginWithUsername:(NSString *)username
                 password:(NSString *)password
               completion:(void (^)(SPUserModel * _Nullable, NSString * _Nullable))completion {
    __weak typeof(self) weakSelf = self;
    [self seedDefaultDemoUserIfNeededWithCompletion:^(SPUserModel *demoUser) {
        [[SPDatabaseManager sharedManager] fetchUserByUsername:username completion:^(SPUserModel * _Nullable user) {
            if (!user) {
                if (completion) completion(nil, @"账号不存在，请先免费注册（或使用演示账号 lose_sea / 123456）");
                return;
            }
            NSString *computed = [SPCryptoHelper sha256HashForPassword:password salt:user.passwordSalt];
            if (![computed isEqualToString:user.passwordHash]) {
                if (completion) completion(nil, @"密码错误，请重试");
                return;
            }
            weakSelf.currentUser = user;
            [SPKeychainHelper saveString:user.userId forKey:kSPKeychainUserIdKey];
            if (completion) completion(user, nil);
        }];
    }];
}

- (void)registerWithNickname:(NSString *)nickname
                    username:(NSString *)username
                    password:(NSString *)password
                  completion:(void (^)(SPUserModel * _Nullable, NSString * _Nullable))completion {
    __weak typeof(self) weakSelf = self;
    [[SPDatabaseManager sharedManager] fetchUserByUsername:username completion:^(SPUserModel * _Nullable existing) {
        if (existing) {
            if (completion) completion(nil, @"该用户名已被注册，请更换用户名");
            return;
        }
        SPUserModel *user = [[SPUserModel alloc] init];
        user.userId = [[NSUUID UUID] UUIDString];
        user.username = username;
        user.nickname = nickname;
        user.passwordSalt = [SPCryptoHelper generateRandomSalt];
        user.passwordHash = [SPCryptoHelper sha256HashForPassword:password salt:user.passwordSalt];
        user.createdAt = [[NSDate date] timeIntervalSince1970];
        user.updatedAt = user.createdAt;
        [[SPDatabaseManager sharedManager] saveUser:user completion:^(BOOL success) {
            if (success) {
                weakSelf.currentUser = user;
                [SPKeychainHelper saveString:user.userId forKey:kSPKeychainUserIdKey];
                if (completion) completion(user, nil);
            } else {
                if (completion) completion(nil, @"注册失败，请重试");
            }
        }];
    }];
}

- (void)updateNickname:(NSString *)nickname completion:(nullable void (^)(BOOL))completion {
    if (!self.currentUser || nickname.length == 0) {
        if (completion) completion(NO);
        return;
    }
    self.currentUser.nickname = nickname;
    [[SPDatabaseManager sharedManager] updateNickname:nickname forUserId:self.currentUser.userId completion:completion];
}

- (void)logout {
    self.currentUser = nil;
    [SPKeychainHelper deleteValueForKey:kSPKeychainUserIdKey];
}

@end
