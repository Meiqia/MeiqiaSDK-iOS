//
//  MQChatViewConfig.m
//  MeiQiaSDK
//
//  Created by ijinmao on 15/10/29.
//  Copyright © 2015年 MeiQia Inc. All rights reserved.
//

#import "MQChatViewConfig.h"
#import "MQChatDeviceUtil.h"
#import "MQChatFileUtil.h"
#import "MQAssetUtil.h"
#import "MQBundleUtil.h"

NSString * const MQChatViewKeyboardResignFirstResponderNotification = @"MQChatViewKeyboardResignFirstResponderNotification";
NSString * const MQAudioPlayerDidInterruptNotification = @"MQAudioPlayerDidInterruptNotification";
NSString * const MQChatTableViewShouldRefresh = @"MQChatTableViewShouldRefresh";


@implementation MQChatViewConfig

+ (instancetype)sharedConfig {
    static MQChatViewConfig *_sharedConfig = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        _sharedConfig = [[MQChatViewConfig alloc] init];
    });
    return _sharedConfig;
}

- (instancetype)init {
    if (self = [super init]) {
        [self setConfigToDefault];
    }
    return self;
}

- (void)setConfigToDefault {
    
    self.chatViewStyle = [MQChatViewStyle defaultStyle];
    
    self.hidesBottomBarWhenPushed   = true;
//    self.isCustomizedChatViewFrame  = false;
    self.chatViewFrame              = [MQChatDeviceUtil getDeviceScreenRect];
    self.chatViewControllerPoint    = CGPointMake(0, 0);
    
    self.numberRegexs = [[NSMutableArray alloc] initWithArray:@[@"^(\\d{3,4}-?)\\d{7,8}$", @"^1[3|4|5|7|8]\\d{9}", @"[0-9]\\d{4,10}"]];
    self.linkRegexs   = [[NSMutableArray alloc] initWithArray:@[@"((http[s]{0,1}|ftp)://[a-zA-Z0-9\\.\\-]+\\.([a-zA-Z]{2,4})(:\\d+)?(/[a-zA-Z0-9\\.\\-~!@#$%^&*+?:_/=<>]*)?)|([a-zA-Z0-9\\.\\-]+\\.([a-zA-Z]{2,4})(:\\d+)?(/[a-zA-Z0-9\\.\\-~!@#$%^&*+?:_/=<>]*)?)"]];
    self.emailRegexs  = [[NSMutableArray alloc] initWithArray:@[@"[A-Z0-9a-z\\._%+-]+@([A-Za-z0-9-]+\\.)+[A-Za-z]{2,4}"]];
    
    self.chatWelcomeText        = @"";
    self.agentName              = @"";
    self.chatWelcomeText        = @"";
    self.agentName              = @"";
    self.scheduledAgentId       = nil;
    self.notScheduledAgentId    = nil;
    self.scheduledGroupId       = nil;
    self.customizedId           = @"";
    self.navTitleText           = nil;
    self.localizedLanguageStr   = nil;
    
    self.incomingDefaultAvatarImage     = [MQAssetUtil incomingDefaultAvatarImage];
    _outgoingDefaultAvatarImage     = [MQAssetUtil outgoingDefaultAvatarImage]; //用户可以指定头像，如果指定了头像，在用户上线之后，将头像指定给上线后的用户

    self.enableEventDispaly      = false;
    self.enableSendVoiceMessage  = true;
    self.enableSendImageMessage  = true;
    self.enableSendEmoji         = true;
    self.enableMessageImageMask  = true;
    self.enableMessageSound      = true;
    self.enableTopPullRefresh    = false;
    self.enableBottomPullRefresh = false;
    self.enableVoiceRecordBlurView = false;
    self.shouldUploadOutgoingAvartar = NO;
    self.enablePhotoLibraryEdit  = true;
    
    self.enableChatWelcome         = false;
    self.enableTopAutoRefresh      = true;
    self.isPushChatView            = true;
    self.enableShowNewMessageAlert = true;
    self.enableEvaluationButton    = true;
    self.shouldUploadOutgoingAvartar = NO;
    
    self.maxVoiceDuration               = 60;
    
    self.incomingMsgSoundFileName       = @"MQNewMessageRing.mp3";
    self.outgoingMsgSoundFileName       = @"MQSendMessageRing.mp3";
    
    self.preSendMessages = nil;
    self.productCardCallBack = nil;
    self.productCardTapCallback = nil;
    self.linkTapCallback = nil;
    
#pragma 以下配置是美洽SDK用户所用到的配置
#ifdef INCLUDE_MEIQIA_SDK
    self.enableSyncServerMessage = true;
    self.enableInitHistoryMessage = YES;
    self.MQClientId             = @"";
    
    self.scheduleRule                   = 0;
    self.clientInfo                     = nil;
    
    self.updateClientInfoUseOverride = NO;
    
#endif
}

- (void)setOutgoingDefaultAvatarImage:(UIImage *)outgoingDefaultAvatarImage {
    _outgoingDefaultAvatarImage = outgoingDefaultAvatarImage;
    self.shouldUploadOutgoingAvartar = YES;//如果用户修改了默认头像，标记用户上线之后去更新当前用户头像
}

+ (BOOL)isSystemCommunicationScheme:(NSString *)scheme {
    if (scheme.length == 0) {
        return NO;
    }
    NSString *lower = scheme.lowercaseString;
    return [lower isEqualToString:@"tel"] || [lower isEqualToString:@"mailto"] || [lower isEqualToString:@"sms"];
}

- (void)handleProductCardTapWithMessage:(MQProductCardMessage *)productCard {
    if (self.productCardTapCallback) {
        self.productCardTapCallback(productCard);
        return;
    }
    NSString *productUrl = productCard.productUrl ?: @"";
    if (self.productCardCallBack) {
        self.productCardCallBack(productUrl);
    } else if (productUrl.length > 0) {
        NSURL *targetURL = [NSURL URLWithString:productUrl];
        if (targetURL) {
            [[UIApplication sharedApplication] openURL:targetURL options:@{} completionHandler:nil];
        }
    }
}

- (BOOL)interceptTextLinkTapWithURL:(NSURL *)url messageId:(NSString *)messageId {
    if (!url || !self.linkTapCallback) {
        return NO;
    }
    if ([MQChatViewConfig isSystemCommunicationScheme:url.scheme]) {
        return NO;
    }
    NSString *rawString = url.absoluteString ?: @"";
    if (rawString.length == 0) {
        return NO;
    }
    NSString *openString = rawString;
    if ([rawString rangeOfString:@"://"].location == NSNotFound &&
        url.scheme.length == 0 &&
        [rawString rangeOfString:@"."].location != NSNotFound) {
        openString = [NSString stringWithFormat:@"http://%@", rawString];
    }
    self.linkTapCallback(openString);
    return YES;
}

- (void)handleWebLinkTapWithURL:(NSURL *)url messageId:(NSString *)messageId {
    NSString *rawString = url.absoluteString ?: @"";
    if (rawString.length == 0) {
        return;
    }
    if ([rawString rangeOfString:@"://"].location == NSNotFound &&
        [rawString.lowercaseString hasPrefix:@"tel:"]) {
        // 和后台约定的是 tel:182xxxxxxxxx
        NSString *path = [rawString stringByReplacingCharactersInRange:NSMakeRange(0, 4) withString:@"tel://"];
        NSURL *telURL = [NSURL URLWithString:path];
        if (telURL) {
            [[UIApplication sharedApplication] openURL:telURL options:@{} completionHandler:nil];
        }
        return;
    }
    if ([MQChatViewConfig isSystemCommunicationScheme:url.scheme]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        return;
    }
    NSString *openString = ([rawString rangeOfString:@"://"].location == NSNotFound && url.scheme.length == 0)
        ? [NSString stringWithFormat:@"https://%@", rawString]
        : rawString;
    if (self.linkTapCallback) {
        self.linkTapCallback(openString);
        return;
    }
    NSURL *targetURL = [NSURL URLWithString:openString] ?: url;
    if (targetURL) {
        [[UIApplication sharedApplication] openURL:targetURL options:@{} completionHandler:nil];
    }
}

- (void)handleBottomTagLinkTapWithValue:(NSString *)linkValue messageId:(NSString *)messageId {
    if (linkValue.length == 0) {
        return;
    }
    NSString *openString = [linkValue rangeOfString:@"://"].location == NSNotFound
        ? [NSString stringWithFormat:@"http://%@", linkValue]
        : linkValue;
    if (self.linkTapCallback) {
        self.linkTapCallback(openString);
        return;
    }
    NSURL *targetURL = [NSURL URLWithString:openString];
    if (targetURL) {
        [[UIApplication sharedApplication] openURL:targetURL options:@{} completionHandler:nil];
    }
}

@end

#pragma mark -

@implementation MQChatViewConfig(deprecated)
@dynamic enableRoundAvatar;
@dynamic enableSendButton;
@dynamic enableIncomingAvatar;
@dynamic enableOutgoingAvatar;
@dynamic incomingMsgTextColor;
@dynamic incomingBubbleColor;
@dynamic outgoingMsgTextColor;
@dynamic outgoingBubbleColor;
@dynamic eventTextColor;
@dynamic redirectAgentNameColor;
@dynamic navTitleColor;
@dynamic navBarTintColor;
@dynamic navBarColor;
@dynamic pullRefreshColor;
@dynamic incomingDefaultAvatarImage;
@dynamic outgoingDefaultAvatarImage;
@dynamic messageSendFailureImage;
@dynamic photoSenderImage;
@dynamic photoSenderHighlightedImage;
@dynamic voiceSenderImage;
@dynamic voiceSenderHighlightedImage;
@dynamic incomingBubbleImage;
@dynamic outgoingBubbleImage;
@dynamic imageLoadErrorImage;
@dynamic bubbleImageStretchInsets;
@dynamic navBarLeftButton;
@dynamic navBarRightButton;
@dynamic statusBarStyle;
@dynamic didSetStatusBarStyle;

- (id)forwardingTargetForSelector:(SEL)aSelector {
    return self.chatViewStyle;
}

@end
