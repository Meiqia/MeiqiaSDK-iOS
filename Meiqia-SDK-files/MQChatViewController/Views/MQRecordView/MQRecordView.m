//
//  MQRecordView.m
//  MeChatSDK
//
//  Created by Injoy on 14/11/13.
//  Copyright (c) 2014年 MeChat. All rights reserved.
//

#import "MQRecordView.h"
#import "MQImageUtil.h"
#import "MQChatFileUtil.h"
#import "MQToast.h"
#import "MQChatAudioRecorder.h"
#import "MQAssetUtil.h"
#import "MQBundleUtil.h"
#import "MQChatViewConfig.h"

static CGFloat const kMQRecordViewDiameter = 150.0;
static CGFloat const kMQVolumeViewTopMargin = 16.0;
// 底层编码安全兜底余量（主界面在达到 maxVoiceDuration 时主动结束）
static NSTimeInterval const kMQMaxRecordVoiceDurationBackstop = 0.5;

@interface MQRecordView()<MQChatAudioRecorderDelegate>

@end

@implementation MQRecordView
{
    UIView* blurView;
    UIView* recordView;
    UIImageView* volumeView;
    UILabel* tipLabel;
    UILabel* countdownLabel;
    
    UIImage* blurImage;
    BOOL isVisible;
    
    CGFloat recordTime; //录音时长
    CFAbsoluteTime recordStartTime;
    NSTimer *recordTimer;
    MQChatAudioRecorder *audioRecorder;
    NSTimeInterval maxVoiceDuration;
}

-(instancetype)initWithFrame:(CGRect)frame maxRecordDuration:(NSTimeInterval)duration
{
    if (self = [super initWithFrame:frame]) {
        maxVoiceDuration = duration;
        self.revoke = NO;
        self.layer.masksToBounds = YES;
        recordView = [[UIView alloc] init];
        recordView.layer.cornerRadius = 10;
        recordView.backgroundColor = [UIColor colorWithWhite:0 alpha:.8];
        
        blurView = [[UIView alloc] init];
        volumeView = [[UIImageView alloc] init];
        
        tipLabel = [[UILabel alloc] init];
        tipLabel.textColor = [UIColor whiteColor];
        tipLabel.backgroundColor = [UIColor clearColor];
        tipLabel.font = [UIFont boldSystemFontOfSize:14];
        tipLabel.textAlignment = NSTextAlignmentCenter;
        
        if ([MQChatViewConfig sharedConfig].enableVoiceRecordBlurView) {
            [self addSubview:blurView];
        }
        [self addSubview:recordView];
        [recordView addSubview:volumeView];
        [recordView addSubview:tipLabel];

        countdownLabel = [[UILabel alloc] init];
        countdownLabel.textColor = [UIColor whiteColor];
        countdownLabel.backgroundColor = [UIColor clearColor];
        countdownLabel.font = [UIFont monospacedDigitSystemFontOfSize:60 weight:UIFontWeightSemibold];
        countdownLabel.textAlignment = NSTextAlignmentCenter;
        countdownLabel.layer.shadowColor = [UIColor whiteColor].CGColor;
        countdownLabel.layer.shadowRadius = 6.0;
        countdownLabel.layer.shadowOpacity = 0.8;
        countdownLabel.layer.shadowOffset = CGSizeZero;
        countdownLabel.hidden = YES;
        [recordView addSubview:countdownLabel];
        
        audioRecorder = [[MQChatAudioRecorder alloc] initWithMaxRecordDuration:duration + kMQMaxRecordVoiceDurationBackstop];
        audioRecorder.delegate = self;
    }
    return self;
}

- (void)dealloc
{
    [recordTimer invalidate];
    recordTimer = nil;
}

- (void)setRecordMode:(MQRecordMode)recordMode {
    audioRecorder.recordMode = recordMode;
}

- (MQRecordMode)recordMode {
    return audioRecorder.recordMode;
}

- (void)setKeepSessionActive:(BOOL)keepSessionActive {
    audioRecorder.keepSessionActive = keepSessionActive;
}

- (BOOL)keepSessionActive {
    return audioRecorder.keepSessionActive;
}

-(void)setRevoke:(BOOL)revoke
{
    if (revoke != self.revoke) {
        if (revoke) {
            tipLabel.text = [MQBundleUtil localizedStringForKey:@"record_cancel_realse"];
            volumeView.image = [MQAssetUtil recordBackImage];
        }else{
            tipLabel.text = [MQBundleUtil localizedStringForKey:@"record_cancel_swipe"];
            volumeView.image = [MQAssetUtil recordVolume:0];
        }
    }
    _revoke = revoke;
}

-(void)setupUI
{
    recordView.frame = CGRectMake((self.frame.size.width - kMQRecordViewDiameter) / 2,
                                  (self.frame.size.height - kMQRecordViewDiameter) / 2,
                                  kMQRecordViewDiameter, kMQRecordViewDiameter);
    self.marginBottom = self.frame.size.height - recordView.frame.origin.y - recordView.frame.size.height;
    recordView.alpha = 0;
    
    tipLabel.text = [MQBundleUtil localizedStringForKey:@"record_cancel_swipe"];
    tipLabel.frame = CGRectMake(0, kMQRecordViewDiameter - 20 - 12, recordView.frame.size.width, 20);
    
    UIImage *volumeImage = [MQAssetUtil recordVolume:0];
    CGFloat volumeViewHeight = ceilf(recordView.frame.size.height * 4 / 7);
    CGFloat volumeViewWidth = ceilf(volumeImage.size.width / volumeImage.size.height * volumeViewHeight);
    volumeView.frame = CGRectMake(recordView.frame.size.width/2 - volumeViewWidth/2, kMQVolumeViewTopMargin, volumeViewWidth, volumeViewHeight);
    volumeView.image = [MQAssetUtil recordVolume:0];
    
    [UIView animateWithDuration:.2 animations:^{
        recordView.alpha = 1;
    }];
}

- (void)reDisplayRecordView {
    self.hidden = NO;
    if (![MQChatViewConfig sharedConfig].enableVoiceRecordBlurView) {
        return;
    }
    if ([recordView.superview isEqual:self]) {
        [recordView removeFromSuperview];
    }
    if ([blurView.superview isEqual:self]) {
        [blurView removeFromSuperview];
    }
    blurImage = [[MQImageUtil viewScreenshot:self.superview] resizableImageWithCapInsets:UIEdgeInsetsMake(0, 0, 0, 0)];
    [self addSubview:blurView];
    [self addSubview:recordView];
    blurView.frame = CGRectMake(0, 0, blurImage.size.width, blurImage.size.height);
    blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    blurView.layer.contents = (id)blurImage.CGImage;

    if (blurImage) {
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0L), ^{
            UIImage *blur = [MQImageUtil blurryImage:self->blurImage
                                       withBlurLevel:.2
                                       exclusionPath:nil];
            
            dispatch_async(dispatch_get_main_queue(), ^{
                CATransition *transition = [CATransition animation];
                transition.duration = .2;
                transition.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
                transition.type = kCATransitionFade;
                
                [self->blurView.layer addAnimation:transition forKey:nil];
                self->blurView.layer.contents = (id)blur.CGImage;
                
                [self setNeedsLayout];
                [self layoutIfNeeded];
            });
        });
    }
}

//-(void)didMoveToSuperview
//{
//    if (!isVisible) {
//        [self setupUI];
//        isVisible = YES;
//    }
//}

-(void)startRecording
{
    [audioRecorder beginRecording];
    recordStartTime = CFAbsoluteTimeGetCurrent();
    recordTime = 0;
    if (!recordTimer) {
        __weak typeof(self) weakSelf = self;
        recordTimer = [NSTimer timerWithTimeInterval:0.1 repeats:YES block:^(NSTimer * _Nonnull timer) {
            [weakSelf recodTime];
        }];
        [[NSRunLoop mainRunLoop] addTimer:recordTimer forMode:NSRunLoopCommonModes];
    }
}

-(void)recodTime
{
    if (recordStartTime > 0) {
        recordTime = CFAbsoluteTimeGetCurrent() - recordStartTime;
    }
    // 若作为独立录音浮层展示则由自身在满时长时结束；否则作为后台录音组件时交由 MQRecorderView 满时长结束（兜底 +0.3s）
    NSTimeInterval stopLimit = (self.superview != nil) ? maxVoiceDuration : (maxVoiceDuration + 0.3);
    if (recordTime >= stopLimit) {
        NSLog(@"recordView time = %f", recordTime);
        if (self.revoke) {
            [self cancelRecording];
        } else {
            [self stopRecord];
        }
        return;
    }
    if (recordTime >= maxVoiceDuration - 10) {
        volumeView.alpha = 0;
        int remaining = MAX(0, (int)ceil(maxVoiceDuration - recordTime));
        countdownLabel.frame = CGRectMake(0, volumeView.frame.origin.y, recordView.frame.size.width, volumeView.frame.size.height);
        countdownLabel.text = [NSString stringWithFormat:@"%d", remaining];
        countdownLabel.hidden = NO;
    }
    NSLog(@"recordView time = %f", recordTime);
}

-(void)setRecordingVolume:(float)volume
{
    if (!self.revoke) {
        if (volume > .66) {
            volumeView.image = [MQAssetUtil recordVolume:8];
        }else if (volume > .57){
            volumeView.image = [MQAssetUtil recordVolume:7];
        }else if (volume > .48){
            volumeView.image = [MQAssetUtil recordVolume:6];
        }else if (volume > .39){
            volumeView.image = [MQAssetUtil recordVolume:5];
        }else if (volume > .30){
            volumeView.image = [MQAssetUtil recordVolume:4];
        }else if (volume > .21){
            volumeView.image = [MQAssetUtil recordVolume:3];
        }else if (volume > .12){
            volumeView.image = [MQAssetUtil recordVolume:2];
        }else if (volume > .03){
            volumeView.image = [MQAssetUtil recordVolume:1];
        }else{
            volumeView.image = [MQAssetUtil recordVolume:0];
        }
    }
}

//组件终止录音
-(void)stopRecord
{
    if (recordStartTime > 0) {
        recordTime = CFAbsoluteTimeGetCurrent() - recordStartTime;
    }
    if (recordTime < 1 && recordTime >= 0) {
        if (!self.hidden) {
            [MQToast showToast:[MQBundleUtil localizedStringForKey:@"recode_time_too_short"] duration:1 window:self.superview];
        }
        [audioRecorder cancelRecording];
    } else {
        [audioRecorder finishRecording];
    }
    [self setRecordViewToDefaultStatus];
}

//取消录音
- (void)cancelRecording {
    [self setRecordViewToDefaultStatus];
    [audioRecorder cancelRecording];
}

//将录音界面置为默认状态
- (void)setRecordViewToDefaultStatus {
    [recordTimer invalidate];
    recordTimer = nil;
    self.hidden = YES;
    recordStartTime = 0;
    recordTime = 0;
    countdownLabel.hidden = YES;
    volumeView.alpha = 1.0;
    tipLabel.text = [MQBundleUtil localizedStringForKey:@"record_cancel_swipe"];
    volumeView.image = [MQAssetUtil recordVolume:0];
}

-(void)revokerecord {
    self.hidden = YES;
}

-(void)recordError:(NSError*)error
{
    self.hidden = YES;
}

#pragma MQChatAudioRecorderDelegate
- (void)didFinishRecordingWithAMRFilePath:(NSString *)filePath {
    //通知viewController已完成录音
    if (self.recordViewDelegate) {
        if ([self.recordViewDelegate respondsToSelector:@selector(didFinishRecordingWithAMRFilePath:)]) {
            [self.recordViewDelegate didFinishRecordingWithAMRFilePath:filePath];
        }
    }
    //恢复录音界面
    [self setRecordViewToDefaultStatus];
}

- (void)didUpdateAudioVolume:(Float32)volume {
//    [self setRecordingVolume:volume];
    if ([self.recordViewDelegate respondsToSelector:@selector(didUpdateVolumeInRecordView:volume:)]) {
        [self.recordViewDelegate didUpdateVolumeInRecordView:self volume:volume];
    }
}

- (void)didEndRecording {
    [self stopRecord];
}

- (void)didBeginRecording {
    
}

/** 更新frame */
- (void)updateFrame:(CGRect)frame {
    self.frame = frame;
    recordView.frame = CGRectMake((self.frame.size.width - kMQRecordViewDiameter) / 2,
                                  (self.frame.size.height - kMQRecordViewDiameter) / 2,
                                  kMQRecordViewDiameter, kMQRecordViewDiameter);

}

- (BOOL)isRecording {
    return [audioRecorder isRecording];
}

@end
