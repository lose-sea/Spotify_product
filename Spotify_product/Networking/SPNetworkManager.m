//
//  SPNetworkManager.m
//  Spotify_MusicPlayer
//

#import "SPNetworkManager.h"
#import "SPConstants.h"
#import <AFNetworking/AFNetworking.h>

@interface SPNetworkManager ()

@property (nonatomic, strong) AFHTTPSessionManager *sessionManager;
@property (nonatomic, copy, readwrite) NSString *neteaseBaseURL;
@property (nonatomic, assign, readwrite) BOOL isLocalServerAvailable;

@end

@implementation SPNetworkManager

+ (instancetype)sharedManager {
    static SPNetworkManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SPNetworkManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSString *configured = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"SPNeteaseBaseURL"];
        if (![configured isKindOfClass:[NSString class]] || configured.length == 0 || [configured containsString:@"$("]) {
            configured = @"http://localhost:3000";
        }
        _neteaseBaseURL = [configured copy];
        _isLocalServerAvailable = YES;

        NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
        config.timeoutIntervalForRequest = 10.0;
        config.timeoutIntervalForResource = 20.0;
        _sessionManager = [[AFHTTPSessionManager alloc] initWithSessionConfiguration:config];
        _sessionManager.requestSerializer.timeoutInterval = 10.0;
        AFJSONResponseSerializer *serializer = [AFJSONResponseSerializer serializer];
        serializer.removesKeysWithNullValues = YES;
        serializer.acceptableContentTypes = [NSSet setWithObjects:
                                             @"application/json",
                                             @"text/json",
                                             @"text/javascript",
                                             @"text/plain",
                                             @"text/html",
                                             nil];
        _sessionManager.responseSerializer = serializer;
    }
    return self;
}

- (nullable NSURLSessionDataTask *)GETNetease:(NSString *)path
                                   parameters:(nullable NSDictionary *)parameters
                                   completion:(SPNetworkCompletion)completion {
    NSString *fullURL = [self.neteaseBaseURL stringByAppendingString:path ?: @""];
    __weak typeof(self) weakSelf = self;
    return [self.sessionManager GET:fullURL
                         parameters:parameters
                            headers:nil
                           progress:nil
                            success:^(NSURLSessionDataTask * _Nonnull task, id  _Nullable responseObject) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        [strongSelf updateLocalServerAvailability:YES];
        if (completion) {
            completion(responseObject, nil);
        }
    } failure:^(NSURLSessionDataTask * _Nullable task, NSError * _Nonnull error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (error.code == NSURLErrorCancelled) {
            return;
        }
        if (error.code == NSURLErrorCannotConnectToHost ||
            error.code == NSURLErrorTimedOut ||
            error.code == NSURLErrorNetworkConnectionLost ||
            error.code == NSURLErrorNotConnectedToInternet) {
            [strongSelf updateLocalServerAvailability:NO];
        }
        if (completion) {
            completion(nil, error);
        }
    }];
}

- (nullable NSURLSessionDataTask *)GETAbsoluteURL:(NSString *)urlString
                                       parameters:(nullable NSDictionary *)parameters
                                       completion:(SPNetworkCompletion)completion {
    return [self.sessionManager GET:urlString
                         parameters:parameters
                            headers:nil
                           progress:nil
                            success:^(NSURLSessionDataTask * _Nonnull task, id  _Nullable responseObject) {
        if (completion) {
            completion(responseObject, nil);
        }
    } failure:^(NSURLSessionDataTask * _Nullable task, NSError * _Nonnull error) {
        if (error.code == NSURLErrorCancelled) {
            return;
        }
        if (completion) {
            completion(nil, error);
        }
    }];
}

- (void)updateLocalServerAvailability:(BOOL)available {
    if (self.isLocalServerAvailable != available) {
        self.isLocalServerAvailable = available;
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:SPNetworkSourceDidChangeNotification
                                                                object:self
                                                              userInfo:@{@"available": @(available)}];
        });
    }
}

+ (nullable NSString *)upgradedHTTPSURLString:(nullable NSString *)urlString {
    if (urlString.length == 0) return nil;
    if ([urlString hasPrefix:@"http://"]) {
        return [@"https://" stringByAppendingString:[urlString substringFromIndex:7]];
    }
    return urlString;
}

@end
