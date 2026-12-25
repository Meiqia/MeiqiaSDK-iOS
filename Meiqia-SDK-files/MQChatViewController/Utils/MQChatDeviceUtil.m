//
//  MQChatDeviceUtil.m
//  MeiQiaSDK
//
//  Created by ijinmao on 15/10/28.
//  Copyright © 2015年 MeiQia Inc. All rights reserved.
//

#import "MQChatDeviceUtil.h"
#import "MQWindowUtil.h"
#import <AVFoundation/AVFoundation.h>

@implementation MQChatDeviceUtil

+(CGRect)getDeviceScreenRect{
    return [[UIScreen mainScreen] bounds];
}

+(CGRect)getDeviceTabBarRect:(UIViewController*)viewController{
    if (viewController.tabBarController) {
        return viewController.tabBarController.tabBar.frame;
    } else {
        return CGRectMake(0, 0, 0, 0);
    }
}

+(CGRect)getDeviceStatusBarRect{
    return [MQWindowUtil statusBarFrame];
}

+(CGRect)getDeviceNavRect:(UIViewController*)viewController{
    return viewController.navigationController.navigationBar.frame;
}

+(CGRect)getDeviceFrameRect:(UIViewController*)viewController{
    CGRect statusBarRect = [MQWindowUtil statusBarFrame];
    CGRect navRect = viewController.navigationController.navigationBar.frame;
    CGRect tabBarRect = (viewController.tabBarController) ? viewController.tabBarController.tabBar.frame : CGRectMake(0, 0, 0, 0);
    CGRect screenRect = [[UIScreen mainScreen] bounds];
    CGRect frameRect = CGRectMake(navRect.origin.x, statusBarRect.size.height+navRect.size.height, screenRect.size.width, screenRect.size.height-statusBarRect.size.height-navRect.size.height-tabBarRect.size.height);
    return frameRect;
}

+(CGRect)getDeviceScreenRectWithoutTabBar:(UIViewController*)viewController{
    CGRect tabBarRect = (viewController.tabBarController) ? viewController.tabBarController.tabBar.frame : CGRectMake(0, 0, 0, 0);
    CGRect screenRect = [[UIScreen mainScreen] bounds];
    CGRect frameRectWithoutTabBar = CGRectMake(0, 0, screenRect.size.width, screenRect.size.height-tabBarRect.size.height);
    return frameRectWithoutTabBar;
    
}

+ (NSString *)isDeviceSupportImageSourceType:(UIImagePickerControllerSourceType)sourceType {
    if (TARGET_IPHONE_SIMULATOR && (int)sourceType == UIImagePickerControllerSourceTypeCamera) {
        return @"simulator_not_support_camera";
    }
    if ([[[UIDevice currentDevice] systemVersion] floatValue] >= 7.0) {
        //iOS7以上系统
        AVAuthorizationStatus status =[AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];
        if (status == AVAuthorizationStatusDenied || status == AVAuthorizationStatusRestricted) {
            if ((int)sourceType == UIImagePickerControllerSourceTypeCamera){
                return @"not_access_camera";
            } else if ((int)sourceType == UIImagePickerControllerSourceTypePhotoLibrary) {
                return @"not_access_photos";
            } else {
                return nil;
            }
        } else {
            return @"ok";
        }
    } else {
        AVCaptureDevice *inputDevice = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
        AVCaptureDeviceInput *captureInput = [AVCaptureDeviceInput deviceInputWithDevice:inputDevice error:nil];
        if (!captureInput) {
            if ((int)sourceType == UIImagePickerControllerSourceTypeCamera){
                return @"not_access_camera";
            } else if ((int)sourceType == UIImagePickerControllerSourceTypePhotoLibrary) {
                return @"not_access_photos";
            } else {
                return nil;
            }
        } else {
            return @"ok";
        }
    }
}

+ (void)isDeviceSupportMicrophoneWithPermission:(void (^)(BOOL permission))permission {
    if (!permission) {
        return;
    }
    void (^deliver)(BOOL) = ^(BOOL granted) {
        if ([NSThread isMainThread]) {
            permission(granted);
        } else {
            dispatch_async(dispatch_get_main_queue(), ^{
                permission(granted);
            });
        }
    };
    if (@available(iOS 17.0, *)) {
        AVAudioApplicationRecordPermission status = [AVAudioApplication sharedInstance].recordPermission;
        if (status == AVAudioApplicationRecordPermissionGranted) {
            deliver(YES);
            return;
        }
        if (status == AVAudioApplicationRecordPermissionDenied) {
            deliver(NO);
            return;
        }
        [AVAudioApplication requestRecordPermissionWithCompletionHandler:^(BOOL granted) {
            dispatch_async(dispatch_get_main_queue(), ^{
                permission(granted);
            });
        }];
    } else {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        AVAudioSession *session = [AVAudioSession sharedInstance];
        AVAudioSessionRecordPermission status = session.recordPermission;
        if (status == AVAudioSessionRecordPermissionGranted) {
            deliver(YES);
            return;
        }
        if (status == AVAudioSessionRecordPermissionDenied) {
            deliver(NO);
            return;
        }
        [session requestRecordPermission:^(BOOL granted) {
            dispatch_async(dispatch_get_main_queue(), ^{
                permission(granted);
            });
        }];
#pragma clang diagnostic pop
    }
}

@end
