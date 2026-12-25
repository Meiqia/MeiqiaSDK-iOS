//
//  SceneDelegate.m
//  MQEcoboostSDK-test
//
//  Created by Codex on 2026/7/8.
//

#import "SceneDelegate.h"
#import "ViewController.h"
#import <MeiQiaSDK/MQManager.h>

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions API_AVAILABLE(ios(13.0)) {
    if (![scene isKindOfClass:[UIWindowScene class]]) {
        return;
    }

    UIWindow *window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    window.rootViewController = [[UINavigationController alloc] initWithRootViewController:[[ViewController alloc] init]];
    [window makeKeyAndVisible];
    self.window = window;
}

- (void)sceneWillEnterForeground:(UIScene *)scene API_AVAILABLE(ios(13.0)) {
    [MQManager openMeiqiaService];
}

- (void)sceneDidEnterBackground:(UIScene *)scene API_AVAILABLE(ios(13.0)) {
    [MQManager closeMeiqiaService];
}

@end
