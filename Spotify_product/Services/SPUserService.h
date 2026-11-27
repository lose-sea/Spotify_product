//
//  SPUserService.h
//  Spotify_MusicPlayer
//
//  用户会话与认证服务：SHA-256 随机盐哈希 + WCDB 持久化 + Keychain 登录态
//

#import <Foundation/Foundation.h>
#import "SPModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface SPUserService : NSObject

+ (instancetype)sharedService;

/// 当前登录用户（未登录时为 nil）
@property (nonatomic, strong, readonly, nullable) SPUserModel *currentUser;

/// 启动时自动恢复 Keychain 登录态（同时确保默认演示账号 lose_sea/123456 存在）
- (void)restoreSessionWithCompletion:(void (^)(SPUserModel * _Nullable user))completion;

/// 登录验证
- (void)loginWithUsername:(NSString *)username
                 password:(NSString *)password
               completion:(void (^)(SPUserModel * _Nullable user, NSString * _Nullable errorMessage))completion;

/// 注册新账号并自动登录
- (void)registerWithNickname:(NSString *)nickname
                    username:(NSString *)username
                    password:(NSString *)password
                  completion:(void (^)(SPUserModel * _Nullable user, NSString * _Nullable errorMessage))completion;

/// 更新昵称
- (void)updateNickname:(NSString *)nickname completion:(nullable void (^)(BOOL success))completion;

/// 退出登录（清理 Keychain）
- (void)logout;

/// 快捷访客/演示登录（用于 -sp_skip_login 调试参数）
- (void)ensureDemoSessionWithCompletion:(void (^)(SPUserModel *user))completion;

@end

NS_ASSUME_NONNULL_END
