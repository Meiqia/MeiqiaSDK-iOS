//
//  AmrRecordWriter.m
//  MLAudioRecorder
//
//  Created by molon on 5/12/14.
//  Copyright (c) 2014 molon. All rights reserved.
//

#import "AmrRecordWriter.h"

//amr编码
#import "interf_enc.h"

static NSUInteger const kMQAmrFramePCMBytes = 320; // 160 samples * 2 bytes = 20ms @ 8000Hz
static double const kMQAmrFrameDurationSeconds = 0.02;

@interface AmrRecordWriter()
{
    FILE *_file;
    void *_destate;
    short _pcmRemainder[160]; // 320 bytes, 2-byte aligned for 16-bit PCM
    NSUInteger _pcmRemainderLength;
    NSUInteger _recordedFrameCount;
}

@property (nonatomic, assign) unsigned long recordedFileSize;
@property (nonatomic, assign) double recordedSecondCount;

@end

@implementation AmrRecordWriter

- (BOOL)createFileWithRecorder:(MLAudioRecorder*)recoder;
{
    _destate = 0;
    // amr 压缩句柄
    _destate = Encoder_Interface_init(0);
    
    if(_destate==0){
        return NO;
    }
    
    //建立amr文件
    _file = fopen((const char *)[self.filePath UTF8String], "wb+");
    if (_file==0) {
        NSLog(@"建立文件失败:%s",__FUNCTION__);
        return NO;
    }
    
    self.recordedFileSize = 0;
    self.recordedSecondCount = 0;
    _pcmRemainderLength = 0;
    _recordedFrameCount = 0;
    
    //写入文件头
    static const char* amrHeader = "#!AMR\n";
    if(fwrite(amrHeader, 1, strlen(amrHeader), _file)==0){
        return NO;
    }
    
    self.recordedFileSize += strlen(amrHeader);
    
    return YES;
}

- (BOOL)encodeAndWriteOnePCMFrame:(const short *)pcmFrame withRecorder:(MLAudioRecorder *)recoder reachedLimit:(BOOL *)reachedLimit
{
    if (reachedLimit) {
        *reachedLimit = NO;
    }
    if (self.maxSecondCount > 0 && (_recordedFrameCount + 1) * kMQAmrFrameDurationSeconds > self.maxSecondCount + 1e-6) {
        if (reachedLimit) {
            *reachedLimit = YES;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [recoder stopRecording];
        });
        return YES;
    }

    unsigned char encodedBuffer[320];
    memset(encodedBuffer, 0, sizeof(encodedBuffer));
    int recvLen = Encoder_Interface_Encode(_destate, MR515, pcmFrame, encodedBuffer, 0);
    if (recvLen > 0) {
        if (self.maxFileSize > 0 && self.recordedFileSize + (unsigned long)recvLen > self.maxFileSize) {
            if (reachedLimit) {
                *reachedLimit = YES;
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                [recoder stopRecording];
            });
            return YES;
        }
        if (fwrite(encodedBuffer, 1, (size_t)recvLen, _file) == 0) {
            return NO;
        }
        self.recordedFileSize += (unsigned long)recvLen;
        _recordedFrameCount += 1;
        self.recordedSecondCount = _recordedFrameCount * kMQAmrFrameDurationSeconds;
    }
    return YES;
}

- (BOOL)writeIntoFileWithData:(NSData*)data withRecorder:(MLAudioRecorder*)recoder inAQ:(AudioQueueRef)inAQ inStartTime:(const AudioTimeStamp *)inStartTime inNumPackets:(UInt32)inNumPackets inPacketDesc:(const AudioStreamPacketDescription*)inPacketDesc
{
    if (!_file || !_destate) {
        return YES;
    }

    const unsigned char *recordingBytes = (const unsigned char *)data.bytes;
    NSUInteger pcmLen = data.length;
    if (pcmLen == 0) {
        return YES;
    }
    if (pcmLen % 2 != 0) {
        pcmLen--; // 16-bit PCM 按双字节对齐
    }

    NSUInteger offset = 0;
    BOOL reachedLimit = NO;

    // 先拼接上一次回调尾部不足 20ms (320 bytes) 的剩余采样，避免丢帧导致录音时长偏短
    unsigned char *remainderBytes = (unsigned char *)_pcmRemainder;
    if (_pcmRemainderLength > 0) {
        NSUInteger needed = kMQAmrFramePCMBytes - _pcmRemainderLength;
        if (pcmLen < needed) {
            memcpy(remainderBytes + _pcmRemainderLength, recordingBytes, pcmLen);
            _pcmRemainderLength += pcmLen;
            return YES;
        }
        memcpy(remainderBytes + _pcmRemainderLength, recordingBytes, needed);
        _pcmRemainderLength = 0;
        offset = needed;

        if (![self encodeAndWriteOnePCMFrame:_pcmRemainder withRecorder:recoder reachedLimit:&reachedLimit]) {
            return NO;
        }
        if (reachedLimit) {
            return YES;
        }
    }

    while (offset + kMQAmrFramePCMBytes <= pcmLen) {
        const short *pPacket = (const short *)(recordingBytes + offset);
        if (![self encodeAndWriteOnePCMFrame:pPacket withRecorder:recoder reachedLimit:&reachedLimit]) {
            return NO;
        }
        if (reachedLimit) {
            return YES;
        }
        offset += kMQAmrFramePCMBytes;
    }

    if (offset < pcmLen) {
        NSUInteger rem = pcmLen - offset;
        memcpy(remainderBytes, recordingBytes + offset, rem);
        _pcmRemainderLength = rem;
    }

    NSLog(@"recorder time = %f", self.recordedSecondCount);
    return YES;
}

- (BOOL)completeWriteWithRecorder:(MLAudioRecorder*)recoder withIsError:(BOOL)isError
{
    _pcmRemainderLength = 0;
    if(_file){
        fclose(_file);
        _file = 0;
    }
    if (_destate){
        Encoder_Interface_exit((void*)_destate);
        _destate = 0;
    }
    
    return YES;
}

- (void)dealloc
{
    if(_file){
        fclose(_file);
        _file = 0;
    }
    if (_destate){
        Encoder_Interface_exit((void*)_destate);
        _destate = 0;
    }
}

@end
