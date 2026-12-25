//
//  MCRecorderView.m
//  Meiqia
//
//  Created by Injoy on 16/5/10.
//  Copyright © 2016年 Injoy. All rights reserved.
//

#import "MQRecorderView.h"
#import "MQAssetUtil.h"
#import "MQChatAudioRecorder.h"
#import "MQToast.h"
#import "MQBundleUtil.h"
#import "MQChatViewConfig.h"


@interface MQRecorderView() //<MQChatAudioRecorderDelegate>



@end

@implementation MQRecorderView
{
    UIView *recordButton;
    UIImageView *micImageView;
    CALayer *volumeLayer;
    
    MQChatAudioRecorder *recorder;
    UILongPressGestureRecognizer *longGesture;
    CGPoint point;
    CGFloat recordTime;
    NSTimer *countdownTimer;
    BOOL isRecording;
}

- (void)dealloc
{
    [countdownTimer invalidate];
    countdownTimer = nil;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    _tipLabel = [[UILabel alloc] init];
    _tipLabel.font = [UIFont systemFontOfSize:18];
    _tipLabel.textColor = [UIColor colorWithRed:118/255.0 green:125/255.0 blue:133/255.0 alpha:1];
    _tipLabel.text = [MQBundleUtil localizedStringForKey:@"mq_audio_status_normal"];
    _tipLabel.textAlignment = NSTextAlignmentCenter;
    _tipLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:_tipLabel];
    [self addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-0-[_tipLabel]-0-|" options:NSLayoutFormatDirectionLeadingToTrailing metrics:nil views:NSDictionaryOfVariableBindings(_tipLabel)]];
    [self addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"V:|-40-[_tipLabel(25)]" options:NSLayoutFormatDirectionLeadingToTrailing metrics:nil views:NSDictionaryOfVariableBindings(_tipLabel)]];
    
    CGFloat micImageViewWH = 48;
    CGFloat recordButtonWH = 90;
    micImageView = [[UIImageView alloc] initWithImage:[MQAssetUtil imageFromBundleWithName:@"rectangle9Copy5"]];
    recordButton = [[UIView alloc] initWithFrame:CGRectMake((self.frame.size.width - recordButtonWH) / 2, 100, recordButtonWH, recordButtonWH)];
    recordButton.backgroundColor = [UIColor colorWithRed: 23/255.0 green: 199/255.0 blue: 209/255.0 alpha: 1];
    [recordButton setAutoresizingMask:(UIViewAutoresizingFlexibleLeftMargin|UIViewAutoresizingFlexibleRightMargin)];
    recordButton.layer.cornerRadius = recordButtonWH / 2;
    
    micImageView.frame = CGRectMake((recordButtonWH - 48)/2, (recordButtonWH - 48)/2, micImageViewWH, micImageViewWH);
    [recordButton addSubview:micImageView];
    [self addSubview:recordButton];
    [micImageView setAutoresizingMask:(UIViewAutoresizingFlexibleLeftMargin|UIViewAutoresizingFlexibleRightMargin)];


    longGesture = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(panGestureRecognizerAction:)];
    longGesture.delaysTouchesBegan = NO;
    longGesture.delaysTouchesEnded = NO;
    longGesture.minimumPressDuration = 0;
    [recordButton addGestureRecognizer:longGesture];
    
    volumeLayer = [CALayer layer];
    volumeLayer.opacity = 0.25;
    [self changeVolumeLayerDiameter:volumeLayer.frame.size.width];
    [self.layer insertSublayer:volumeLayer below:recordButton.layer];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    
    volumeLayer.position = recordButton.center;
}

- (NSTimeInterval)maxRecordDuration {
    NSTimeInterval maxDuration = [MQChatViewConfig sharedConfig].maxVoiceDuration;
    return maxDuration > 0 ? maxDuration : 60.0;
}

- (void)startCountdownTimer {
    [self stopCountdownTimer];
    __weak typeof(self) weakSelf = self;
    countdownTimer = [NSTimer timerWithTimeInterval:0.1 repeats:YES block:^(NSTimer * _Nonnull timer) {
        [weakSelf updateCountdownAndCheckTimeout];
    }];
    [[NSRunLoop mainRunLoop] addTimer:countdownTimer forMode:NSRunLoopCommonModes];
}

- (void)stopCountdownTimer {
    if (countdownTimer) {
        [countdownTimer invalidate];
        countdownTimer = nil;
    }
}

- (void)updateCountdownAndCheckTimeout {
    if (!isRecording || recordTime <= 0) {
        return;
    }
    NSTimeInterval maxDuration = [self maxRecordDuration];
    CGFloat time = [self getRecordTime];
    if (time >= maxDuration) {
        BOOL shouldCancel = (point.y < 50);
        [self reUI];
        if (shouldCancel) {
            if ([self.delegate respondsToSelector:@selector(recordCanceld)]) {
                [self.delegate recordCanceld];
            }
        } else {
            if ([self.delegate respondsToSelector:@selector(recordEnd)]) {
                [self.delegate recordEnd];
            }
        }
        return;
    }
    
    NSTimeInterval countdownStart = MAX(0.0, maxDuration - 10.0);
    if (time >= countdownStart) {
        long remaining = MAX(0L, (long)ceil(maxDuration - time));
        if (point.y < 50) {
            self.tipLabel.text = [NSString stringWithFormat:[MQBundleUtil localizedStringForKey:@"mq_record_count_down"], remaining];
        } else {
            self.tipLabel.text = [NSString stringWithFormat:[MQBundleUtil localizedStringForKey:@"mq_record_will_send"], remaining];
        }
    } else {
        if (point.y < 50) {
            self.tipLabel.text = [MQBundleUtil localizedStringForKey:@"record_cancel_realse"];
        } else {
            self.tipLabel.text = [MQBundleUtil localizedStringForKey:@"record_cancel_swipe"];
        }
    }
}

- (void)changeVolumeLayerDiameter:(CGFloat)dia_ {
    CGFloat dia;
    if (!isRecording && dia_ <= 1) {
        dia = recordButton.frame.size.width;
    } else {
        dia = dia_ > 1 ? dia_ : recordButton.frame.size.width + 8 * sqrt(MAX(0.0, dia_) * 100);
    }
    
    CGRect frame = CGRectMake(recordButton.center.x - dia/2, recordButton.center.y - dia/2, dia, dia);
    volumeLayer.frame = frame;
    volumeLayer.cornerRadius = dia/2;
    volumeLayer.backgroundColor = recordButton.backgroundColor.CGColor;
    
    if (isRecording) {
        [self updateCountdownAndCheckTimeout];
    }
}

- (CGFloat)getRecordTime {
    if (recordTime > 0) {
        return CFAbsoluteTimeGetCurrent() - recordTime;
    } else {
        return 0;
    }
}

- (void)syncRecordStartTime {
    if (isRecording) {
        recordTime = CFAbsoluteTimeGetCurrent();
    }
}

- (void)panGestureRecognizerAction:(UIGestureRecognizer*)sender {
    point = [sender locationInView:self];
    if (sender.state == UIGestureRecognizerStateBegan) {
        isRecording = YES;
        recordTime = CFAbsoluteTimeGetCurrent();
        self.tipLabel.text = [MQBundleUtil localizedStringForKey:@"record_cancel_swipe"];
        [self startCountdownTimer];
        
        if ([self.delegate respondsToSelector:@selector(recordStarted)]) {
            [self.delegate recordStarted];
        }
    } else if (sender.state == UIGestureRecognizerStateEnded || sender.state == UIGestureRecognizerStateCancelled) {
        if (!isRecording) {
            return;
        }
        CGFloat elapsed = [self getRecordTime];
        BOOL shouldCancel = (point.y < 50);
        [self reUI];
        if (shouldCancel) {
            if ([self.delegate respondsToSelector:@selector(recordCanceld)]) {
                [self.delegate recordCanceld];
            }
        } else {
            //录音时间需要大于1秒
            if (elapsed < 1) {
                [MQToast showToast:[MQBundleUtil localizedStringForKey:@"recode_time_too_short"] duration:0.2 window:self.window];
                if ([self.delegate respondsToSelector:@selector(recordCanceld)]) {
                    [self.delegate recordCanceld];
                }
            } else {
                if ([self.delegate respondsToSelector:@selector(recordEnd)]) {
                    [self.delegate recordEnd];
                }
            }
        }
    } else if (sender.state == UIGestureRecognizerStateChanged) {
        if (!isRecording) {
            return;
        }
        if (point.y < 50) {
            micImageView.image = [MQAssetUtil imageFromBundleWithName:@"exit_recording"];
            recordButton.backgroundColor = [UIColor colorWithRed: 150/255.0 green: 159/255.0 blue: 170/255.0 alpha: 1];
        } else {
            micImageView.image = [MQAssetUtil imageFromBundleWithName:@"rectangle9Copy5"];
            recordButton.backgroundColor = [UIColor colorWithRed: 23/255.0 green: 199/255.0 blue: 209/255.0 alpha: 1];
        }
        volumeLayer.backgroundColor = recordButton.backgroundColor.CGColor;
        [self updateCountdownAndCheckTimeout];
    }
}

- (void)reUI {
    isRecording = NO;
    [self stopCountdownTimer];
    recordTime = -1;
    micImageView.image = [MQAssetUtil imageFromBundleWithName:@"rectangle9Copy5"];
    recordButton.backgroundColor = [UIColor colorWithRed: 23/255.0 green: 199/255.0 blue: 209/255.0 alpha: 1];
    [self changeVolumeLayerDiameter:recordButton.frame.size.width];
    self.tipLabel.text = [MQBundleUtil localizedStringForKey:@"mq_audio_status_normal"];
}

@end
