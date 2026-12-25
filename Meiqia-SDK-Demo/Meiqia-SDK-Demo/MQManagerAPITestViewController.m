//
//  MQManagerAPITestViewController.m
//  MQEcoboostSDK-test
//
//  Created by qipeng_yuhao on 2019/12/4.
//  Copyright © 2019 ijinmao. All rights reserved.
//

#import "MQManagerAPITestViewController.h"
#import <MeiQiaSDK/MeiqiaSDK.h>

@interface MQManagerAPITestViewController ()

@end

@implementation MQManagerAPITestViewController


- (void)viewDidLoad {
    [super viewDidLoad];
    // Do any additional setup after loading the view.
    
    self.view.backgroundColor = UIColor.whiteColor;
    
    /**
     typedef NS_ENUM(NSUInteger, MQState) {
         MQStateUninitialized,
         MQStateInitialized,
         MQStateOffline, // not using
         MQStateUnallocatedAgent,
         MQStateAllocatingAgent,
         MQStateAllocatedAgent,
         MQStateBlacklisted,
         MQStateQueueing,
     };
     */
    NSLog(@"currentState:%lu",(unsigned long)[MQManager getCurrentState]);
    NSLog(@"localAppKeys:%@",[MQManager getLocalAppKeys]);
    NSLog(@"currentAppKey:%@",[MQManager getCurrentAppKey]);
    NSLog(@"currentClientinfo:%@",[MQManager getCurrentClientInfo]);
    
    [MQManager addStateObserverWithBlock:^(MQState oldState, MQState newState, NSDictionary *value, NSError *error) {
        NSLog(@"addStateObserverWithBlock\n oldState:%lu newState:%lu",(unsigned long)oldState,(unsigned long)newState);
    } withKey:@"MQManagerAPITestViewController"];
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event{
    [MQManager removeStateChangeObserverWithKey:@"MQManagerAPITestViewController"];
}

@end
