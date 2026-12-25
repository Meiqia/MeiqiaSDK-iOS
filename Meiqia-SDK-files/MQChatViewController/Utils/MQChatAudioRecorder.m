//
//  MQChatAudioRecorder.m
//  MQChatViewControllerDemo
//
//  Created by ijinmao on 15/11/2.
//  Copyright © 2015年 ijinmao. All rights reserved.
//

#import "MQChatAudioRecorder.h"
#import "MQWindowUtil.h"
#import "MQBundleUtil.h"
#import "interf_enc.h"
#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>

static NSUInteger const kMQAmrFramePCMBytes = 320; // 160 samples * 2 bytes = 20ms @ 8000Hz
static double const kMQAmrFrameDurationSeconds = 0.02;
static NSUInteger const kMQDefaultMaxAmrFileSize = 1024 * 256;
static NSTimeInterval const kMQMeterRefreshInterval = 0.08;

@interface MQChatAudioRecorder() <AVAudioRecorderDelegate>

@property (nonatomic, strong) AVAudioRecorder *audioRecorder;
@property (nonatomic, strong) NSTimer *meterTimer;
@property (nonatomic, strong) dispatch_queue_t encodeQueue;
@property (nonatomic, copy) NSString *amrFilePath;
@property (nonatomic, assign) NSTimeInterval maxRecordDuration;
@property (nonatomic, assign) NSUInteger maxFileSize;

@end

@implementation MQChatAudioRecorder {
    // 是否取消了录音
    BOOL isCancelRecording;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self stopMeterTimer];
    if (self.audioRecorder.isRecording) {
        self.audioRecorder.delegate = nil;
        [self.audioRecorder stop];
        [self.audioRecorder deleteRecording];
    }
}

- (instancetype)initWithMaxRecordDuration:(NSTimeInterval)duration {
    self = [super init];
    if (self) {
        isCancelRecording = NO;
        NSString *documentsPath = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
        self.amrFilePath = [documentsPath stringByAppendingPathComponent:@"record.amr"];
        self.maxRecordDuration = duration > 0 ? duration : 60.0;
        self.maxFileSize = kMQDefaultMaxAmrFileSize;
        self.encodeQueue = dispatch_queue_create("com.meiqia.MQChatAudioRecorder.encodeQueue", DISPATCH_QUEUE_SERIAL);

        // 音频变化的系统通知
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(audioSessionDidChangeInterruptionType:)
                                                     name:AVAudioSessionInterruptionNotification
                                                   object:[AVAudioSession sharedInstance]];
    }
    return self;
}

#pragma mark - Audio Session Interruption

- (void)audioSessionDidChangeInterruptionType:(NSNotification *)notification {
    AVAudioSessionInterruptionType interruptionType = [[[notification userInfo]
                                                        objectForKey:AVAudioSessionInterruptionTypeKey] unsignedIntegerValue];
    if (AVAudioSessionInterruptionTypeBegan == interruptionType) {
        if (self.audioRecorder.isRecording) {
            [self finishRecording];
        }
        if (self.delegate && [self.delegate respondsToSelector:@selector(didBeginRecording)]) {
            [self.delegate didBeginRecording];
        }
    } else if (AVAudioSessionInterruptionTypeEnded == interruptionType) {
        if (self.delegate && [self.delegate respondsToSelector:@selector(didEndRecording)]) {
            [self.delegate didEndRecording];
        }
    }
}

#pragma mark - Recording Control

- (AVAudioSessionCategoryOptions)resolvedRecordSessionOptions {
    AVAudioSessionCategoryOptions options = (AVAudioSessionCategoryOptions)self.recordMode;
    options |= AVAudioSessionCategoryOptionDefaultToSpeaker;
#if defined(__IPHONE_26_0) && __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_26_0
    options |= AVAudioSessionCategoryOptionAllowBluetoothHFP;
#else
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    options |= AVAudioSessionCategoryOptionAllowBluetooth;
#pragma clang diagnostic pop
#endif
    return options;
}

- (void)beginRecording {
    if (self.audioRecorder.isRecording) {
        return;
    }
    isCancelRecording = NO;

    AVAudioSession *session = [AVAudioSession sharedInstance];
    NSError *error = nil;
    BOOL ret = [session setCategory:AVAudioSessionCategoryPlayAndRecord
                               mode:AVAudioSessionModeDefault
                            options:[self resolvedRecordSessionOptions]
                              error:&error];
    if (!ret) {
        NSLog(@"[MQChatAudioRecorder] setCategory failed: %@", error);
        [self presentRecordErrorWithMessage:@"为AVAudioSession设置Category失败"];
        return;
    }

    ret = [session setActive:YES error:&error];
    if (!ret) {
        NSLog(@"[MQChatAudioRecorder] setActive failed: %@", error);
        [self presentRecordErrorWithMessage:@"Active AVAudioSession失败"];
        return;
    }

    NSString *tempWavName = [NSString stringWithFormat:@"mq_record_%@.wav", [NSUUID UUID].UUIDString];
    NSURL *wavURL = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:tempWavName]];
    [[NSFileManager defaultManager] removeItemAtURL:wavURL error:nil];

    NSDictionary *settings = @{
        AVFormatIDKey: @(kAudioFormatLinearPCM),
        AVSampleRateKey: @8000.0,
        AVNumberOfChannelsKey: @1,
        AVLinearPCMBitDepthKey: @16,
        AVLinearPCMIsBigEndianKey: @NO,
        AVLinearPCMIsFloatKey: @NO,
        AVLinearPCMIsNonInterleaved: @NO,
    };

    AVAudioRecorder *recorder = [[AVAudioRecorder alloc] initWithURL:wavURL settings:settings error:&error];
    if (!recorder || error) {
        NSLog(@"[MQChatAudioRecorder] initWithURL failed: %@", error);
        [self deactivateAudioSessionIfNeeded];
        [self presentRecordErrorWithMessage:@"初始化录音器失败"];
        return;
    }

    recorder.delegate = self;
    recorder.meteringEnabled = YES;
    if (![recorder prepareToRecord]) {
        NSLog(@"[MQChatAudioRecorder] prepareToRecord failed");
        [self deactivateAudioSessionIfNeeded];
        [self presentRecordErrorWithMessage:@"准备录音失败"];
        return;
    }

    BOOL started = self.maxRecordDuration > 0 ? [recorder recordForDuration:self.maxRecordDuration] : [recorder record];
    if (!started) {
        NSLog(@"[MQChatAudioRecorder] record failed (inputAvailable=%d, route=%@)", session.isInputAvailable, session.currentRoute);
        [recorder deleteRecording];
        [self deactivateAudioSessionIfNeeded];
        [self presentRecordErrorWithMessage:@"开始录音失败"];
        return;
    }

    self.audioRecorder = recorder;
    [self startMeterTimer];
}

- (void)cancelRecording {
    if (!self.audioRecorder) {
        return;
    }
    isCancelRecording = YES;
    [self stopMeterTimer];

    AVAudioRecorder *recorder = self.audioRecorder;
    self.audioRecorder = nil;
    recorder.delegate = nil;
    if (recorder.isRecording) {
        [recorder stop];
    }
    [recorder deleteRecording];
    [self deactivateAudioSessionIfNeeded];
}

- (void)finishRecording {
    if (!self.audioRecorder) {
        return;
    }
    [self finalizeRecordingWithRecorder:self.audioRecorder shouldStop:YES];
}

- (BOOL)isRecording {
    return self.audioRecorder.isRecording;
}

#pragma mark - Finalize & AMR Encoding

- (void)finalizeRecordingWithRecorder:(AVAudioRecorder *)recorder shouldStop:(BOOL)shouldStop {
    if (!recorder) {
        return;
    }
    BOOL cancelled = isCancelRecording;
    isCancelRecording = NO;

    [self stopMeterTimer];
    if (self.audioRecorder == recorder) {
        self.audioRecorder = nil;
    }
    recorder.delegate = nil;

    NSURL *wavURL = recorder.url;
    if (shouldStop && recorder.isRecording) {
        [recorder stop];
    }
    [self deactivateAudioSessionIfNeeded];

    if (cancelled) {
        if (wavURL) {
            [[NSFileManager defaultManager] removeItemAtURL:wavURL error:nil];
        }
        return;
    }

    NSString *wavPath = wavURL.path;
    NSString *amrPath = [self.amrFilePath copy];
    NSTimeInterval maxDuration = self.maxRecordDuration;
    NSUInteger maxFileSize = self.maxFileSize;
    Class recorderClass = [self class];
    __weak typeof(self) weakSelf = self;

    dispatch_async(self.encodeQueue, ^{
        NSUInteger encodedFrames = [recorderClass encodeWAVFileAtPath:wavPath
                                                      toAMRFileAtPath:amrPath
                                                          maxDuration:maxDuration
                                                          maxFileSize:maxFileSize];
        if (wavPath.length > 0) {
            [[NSFileManager defaultManager] removeItemAtPath:wavPath error:nil];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            if (encodedFrames == 0) {
                NSLog(@"[MQChatAudioRecorder] 录音数据为空，未生成有效 AMR 帧");
                [strongSelf presentRecordErrorWithMessage:@"录音失败，未采集到有效音频"];
                return;
            }
            NSLog(@"录音结束 (%.2fs)", encodedFrames * kMQAmrFrameDurationSeconds);
            [strongSelf didFinishRecord];
        });
    });
}

+ (BOOL)extractPCMDataRangeFromWAVData:(NSData *)wavData offset:(NSUInteger *)outOffset length:(NSUInteger *)outLength {
    if (wavData.length < 12) {
        return NO;
    }
    const uint8_t *bytes = (const uint8_t *)wavData.bytes;
    if (memcmp(bytes, "RIFF", 4) != 0 || memcmp(bytes + 8, "WAVE", 4) != 0) {
        return NO;
    }
    NSUInteger pos = 12;
    while (pos + 8 <= wavData.length) {
        uint32_t chunkSize = (uint32_t)bytes[pos + 4] |
                             ((uint32_t)bytes[pos + 5] << 8) |
                             ((uint32_t)bytes[pos + 6] << 16) |
                             ((uint32_t)bytes[pos + 7] << 24);
        NSUInteger dataStart = pos + 8;
        if (memcmp(bytes + pos, "data", 4) == 0) {
            NSUInteger available = wavData.length - dataStart;
            NSUInteger pcmLength = MIN((NSUInteger)chunkSize, available);
            if (outOffset) {
                *outOffset = dataStart;
            }
            if (outLength) {
                *outLength = pcmLength;
            }
            return YES;
        }
        NSUInteger paddedSize = (NSUInteger)chunkSize + (chunkSize & 1U);
        if (paddedSize > wavData.length - dataStart) {
            break;
        }
        pos = dataStart + paddedSize;
    }
    return NO;
}

+ (NSUInteger)encodeWAVFileAtPath:(NSString *)wavPath
                  toAMRFileAtPath:(NSString *)amrPath
                      maxDuration:(NSTimeInterval)maxDuration
                      maxFileSize:(NSUInteger)maxFileSize {
    if (wavPath.length == 0 || amrPath.length == 0) {
        return 0;
    }
    NSData *wavData = [NSData dataWithContentsOfFile:wavPath];
    NSUInteger pcmOffset = 0;
    NSUInteger pcmLength = 0;
    if (![self extractPCMDataRangeFromWAVData:wavData offset:&pcmOffset length:&pcmLength] || pcmLength < kMQAmrFramePCMBytes) {
        NSLog(@"[MQChatAudioRecorder] WAV 解析失败或无有效 PCM 数据: wavSize=%lu, pcmLength=%lu",
              (unsigned long)wavData.length, (unsigned long)pcmLength);
        return 0;
    }

    void *enstate = Encoder_Interface_init(0);
    if (!enstate) {
        return 0;
    }

    FILE *amrFile = fopen([amrPath fileSystemRepresentation], "wb");
    if (!amrFile) {
        Encoder_Interface_exit(enstate);
        return 0;
    }

    static const char *amrHeader = "#!AMR\n";
    size_t headerLen = strlen(amrHeader);
    if (fwrite(amrHeader, 1, headerLen, amrFile) != headerLen) {
        fclose(amrFile);
        Encoder_Interface_exit(enstate);
        return 0;
    }

    const uint8_t *pcmBytes = (const uint8_t *)wavData.bytes + pcmOffset;
    NSUInteger writtenFileSize = headerLen;
    NSUInteger frameCount = 0;
    short alignedFrame[160];
    unsigned char encodedBuffer[64];

    for (NSUInteger offset = 0; offset + kMQAmrFramePCMBytes <= pcmLength; offset += kMQAmrFramePCMBytes) {
        if (maxDuration > 0 && (frameCount + 1) * kMQAmrFrameDurationSeconds > maxDuration + 1e-6) {
            break;
        }
        memcpy(alignedFrame, pcmBytes + offset, kMQAmrFramePCMBytes);
        memset(encodedBuffer, 0, sizeof(encodedBuffer));
        int encodedLen = Encoder_Interface_Encode(enstate, MR515, alignedFrame, encodedBuffer, 0);
        if (encodedLen <= 0) {
            continue;
        }
        if (maxFileSize > 0 && writtenFileSize + (NSUInteger)encodedLen > maxFileSize) {
            break;
        }
        if (fwrite(encodedBuffer, 1, (size_t)encodedLen, amrFile) != (size_t)encodedLen) {
            frameCount = 0;
            break;
        }
        writtenFileSize += (NSUInteger)encodedLen;
        frameCount += 1;
    }

    fclose(amrFile);
    Encoder_Interface_exit(enstate);
    return frameCount;
}

#pragma mark - Level Metering

- (void)startMeterTimer {
    [self stopMeterTimer];
    __weak typeof(self) weakSelf = self;
    NSTimer *timer = [NSTimer timerWithTimeInterval:kMQMeterRefreshInterval repeats:YES block:^(NSTimer * _Nonnull t) {
        [weakSelf updateAudioMeter];
    }];
    [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
    self.meterTimer = timer;
}

- (void)stopMeterTimer {
    if (self.meterTimer) {
        [self.meterTimer invalidate];
        self.meterTimer = nil;
    }
}

- (void)updateAudioMeter {
    AVAudioRecorder *recorder = self.audioRecorder;
    if (!recorder || !recorder.isRecording) {
        return;
    }
    [recorder updateMeters];
    float averagePower = [recorder averagePowerForChannel:0];
    Float32 volume = (averagePower <= -160.0f) ? 0.0f : powf(10.0f, 0.05f * averagePower);
    if (self.delegate && [self.delegate respondsToSelector:@selector(didUpdateAudioVolume:)]) {
        [self.delegate didUpdateAudioVolume:volume];
    }
}

#pragma mark - Helpers

- (void)deactivateAudioSessionIfNeeded {
    if (!self.keepSessionActive) {
        [[AVAudioSession sharedInstance] setActive:NO
                                       withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
                                             error:nil];
    }
}

- (void)presentRecordErrorWithMessage:(NSString *)message {
    dispatch_block_t block = ^{
        [MQWindowUtil presentAlertWithTitle:[MQBundleUtil localizedStringForKey:@"record_error"]
                                    message:message
                                cancelTitle:[MQBundleUtil localizedStringForKey:@"user_confirm"]
                               confirmTitle:nil
                                    handler:nil];
    };
    if ([NSThread isMainThread]) {
        block();
    } else {
        dispatch_async(dispatch_get_main_queue(), block);
    }
}

- (void)didFinishRecord {
    if (self.delegate && [self.delegate respondsToSelector:@selector(didFinishRecordingWithAMRFilePath:)]) {
        [self.delegate didFinishRecordingWithAMRFilePath:self.amrFilePath];
    }
}

#pragma mark - AVAudioRecorderDelegate

- (void)audioRecorderDidFinishRecording:(AVAudioRecorder *)recorder successfully:(BOOL)flag {
    if (self.audioRecorder != recorder) {
        return;
    }
    if (!flag) {
        isCancelRecording = YES;
        [self finalizeRecordingWithRecorder:recorder shouldStop:NO];
        [self presentRecordErrorWithMessage:@"录音中断或编码失败"];
        return;
    }
    [self finalizeRecordingWithRecorder:recorder shouldStop:NO];
}

- (void)audioRecorderEncodeErrorDidOccur:(AVAudioRecorder *)recorder error:(NSError *)error {
    NSLog(@"[MQChatAudioRecorder] encodeError: %@", error);
    if (self.audioRecorder != recorder) {
        return;
    }
    isCancelRecording = YES;
    [self finalizeRecordingWithRecorder:recorder shouldStop:NO];
    [self presentRecordErrorWithMessage:error.localizedDescription ?: @"录音编码失败"];
}

@end
