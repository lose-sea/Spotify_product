//
//  SPNetworkManager.h
//  Spotify_MusicPlayer
//
//  统一网络层封装（基于 AFNetworking）：
//  - 主数据源：本地 NeteaseCloudMusicApi (Info.plist -> SPNeteaseBaseURL)
//  - 兜底数据源：iTunes Search API & LRCLIB（显式标注来源）
//  - 支持任务取消、HTTP -> HTTPS 升级、本地服务状态跟踪
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^SPNetworkCompletion)(id _Nullable responseObject, NSError * _Nullable error);

@interface SPNetworkManager : NSObject

+ (instancetype)sharedManager;

@property (nonatomic, copy, readonly) NSString *neteaseBaseURL;
@property (nonatomic, assign, readonly) BOOL isLocalServerAvailable;

/// 请求本地网易云 API（path 如 @"/search"）
- (nullable NSURLSessionDataTask *)GETNetease:(NSString *)path
                                   parameters:(nullable NSDictionary *)parameters
                                   completion:(SPNetworkCompletion)completion;

/// 请求任意完整 HTTPS URL（用于 iTunes / LRCLIB 兜底）
- (nullable NSURLSessionDataTask *)GETAbsoluteURL:(NSString *)urlString
                                       parameters:(nullable NSDictionary *)parameters
                                       completion:(SPNetworkCompletion)completion;

/// 将音频 http:// 链接安全升级为 https://
+ (nullable NSString *)upgradedHTTPSURLString:(nullable NSString *)urlString;

@end

NS_ASSUME_NONNULL_END
