//
//  AppDelegate.m
//  MQEcoboostSDK-test
//
//  Created by ijinmao on 15/11/11.
//  Copyright © 2015年 ijinmao. All rights reserved.
//

#import "AppDelegate.h"
#import <MeiQiaSDK/MQManager.h>
#import "MQServiceToViewInterface.h"
#import "ViewController.h"
#import "MQNotificationManager.h"
#import <CoreTelephony/CTCellularData.h>
#import <UserNotifications/UserNotifications.h>



@interface AppDelegate ()

@property (nonatomic, assign) BOOL mqRegisterState;
@property (nonatomic, strong) CTCellularData *cellularData;

@end

@implementation AppDelegate


- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    
    //推送注册
    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionBadge | UNAuthorizationOptionSound)
                          completionHandler:^(BOOL granted, NSError * _Nullable error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [application registerForRemoteNotifications];
        });
    }];
    
#pragma mark  集成第一步: 初始化,  参数:appkey
    [self initMeiqiaSDK];
//    [self networkPermissionMonitoring];
    
    if (@available(iOS 13.0, *)) {
        return YES;
    }

    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.rootViewController = [[UINavigationController alloc] initWithRootViewController:[[ViewController alloc] init]];
    [self.window makeKeyAndVisible];
    
    return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options API_AVAILABLE(ios(13.0)) {
    return [[UISceneConfiguration alloc] initWithName:@"Default Configuration" sessionRole:connectingSceneSession.role];
}

#pragma mark  集成第一步: 初始化,  参数:appkey
- (void)initMeiqiaSDK {
    __weak typeof(self) weakSelf = self;
    [MQManager initWithAppkey:@"请输入您的AppKey" completion:^(NSString *clientId, NSError *error) {
        if (!error) {
            weakSelf.mqRegisterState = YES;
            [[MQNotificationManager sharedManager] openMQGroupNotificationServer];
            NSLog(@"美洽 SDK：初始化成功");
        } else {
            weakSelf.mqRegisterState = NO;
            NSLog(@"美洽 SDK：初始化失败:%@",error);
        }
    }];
    
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    #pragma mark  集成第二步: 进入前台 打开meiqia服务
    [MQManager openMeiqiaService];
    
}
- (void)applicationDidEnterBackground:(UIApplication *)application {
    #pragma mark  集成第三步: 进入后台 关闭美洽服务
    [MQManager closeMeiqiaService];
}
- (void)application:(UIApplication *)application didRegisterForRemoteNotificationsWithDeviceToken:(NSData *)deviceToken {
    #pragma mark  集成第四步: 上传设备deviceToken
    NSLog(@"device Token ====%@", deviceToken);
    [MQManager registerDeviceToken:deviceToken];
    
    /*  swift 项目这样处理
     let devicetokenStr = (NSData.init(data: deviceToken).description as NSString).trimmingCharacters(in: NSCharacterSet(charactersIn: "<>") as CharacterSet).replacingOccurrences(of: " ", with: "", options: .literal, range: nil)
     MQManager.registerDeviceTokenString(devicetokenStr)
     */
    
}



- (void)applicationWillResignActive:(UIApplication *)application {
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
}

- (void)applicationWillTerminate:(UIApplication *)application {
}

// 处理第一次安装app，还没授权网络权限，sdk初始化失败问题
- (void)networkPermissionMonitoring {
    self.cellularData = [[CTCellularData alloc] init];
    __weak typeof(self) weakSelf = self;
    self.cellularData.cellularDataRestrictionDidUpdateNotifier=^(CTCellularDataRestrictedState state) {
        switch(state){
            case kCTCellularDataRestricted:
            case kCTCellularDataNotRestricted:
            {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    __strong typeof(weakSelf) strongSelf = weakSelf;
                    if (strongSelf && !strongSelf.mqRegisterState) {
                        strongSelf.mqRegisterState = YES;
                        [strongSelf initMeiqiaSDK];
                    }
                });
            }
                break;
            default:
                break;
        }
    };
}
@end
