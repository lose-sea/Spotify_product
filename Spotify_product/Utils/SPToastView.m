//
//  SPToastView.m
//  Spotify_MusicPlayer
//

#import "SPToastView.h"
#import <Masonry/Masonry.h>

@implementation SPToastView

+ (void)showMessage:(NSString *)message {
    if (message.length == 0) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *keyWindow = nil;
        for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive &&
                [scene isKindOfClass:[UIWindowScene class]]) {
                for (UIWindow *w in scene.windows) {
                    if (w.isKeyWindow) {
                        keyWindow = w;
                        break;
                    }
                }
            }
            if (keyWindow) break;
        }
        if (!keyWindow) return;

        UIView *container = [[UIView alloc] init];
        container.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.94];
        container.layer.cornerRadius = 20.0;
        container.layer.shadowColor = [UIColor blackColor].CGColor;
        container.layer.shadowOpacity = 0.25;
        container.layer.shadowRadius = 8.0;
        container.layer.shadowOffset = CGSizeMake(0, 3);
        container.alpha = 0.0;
        container.userInteractionEnabled = NO;

        UILabel *label = [[UILabel alloc] init];
        label.text = message;
        label.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightMedium];
        label.textColor = [UIColor whiteColor];
        label.numberOfLines = 2;
        label.textAlignment = NSTextAlignmentCenter;
        [container addSubview:label];

        [label mas_makeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(container).insets(UIEdgeInsetsMake(10.0, 18.0, 10.0, 18.0));
        }];

        [keyWindow addSubview:container];
        [container mas_makeConstraints:^(MASConstraintMaker *make) {
            make.centerX.equalTo(keyWindow);
            make.bottom.equalTo(keyWindow.mas_safeAreaLayoutGuideBottom).offset(-128.0);
            make.width.lessThanOrEqualTo(keyWindow).offset(-48.0);
        }];

        [UIView animateWithDuration:0.2 animations:^{
            container.alpha = 1.0;
        } completion:^(BOOL finished) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [UIView animateWithDuration:0.25 animations:^{
                    container.alpha = 0.0;
                } completion:^(BOOL done) {
                    [container removeFromSuperview];
                }];
            });
        }];
    });
}

@end
