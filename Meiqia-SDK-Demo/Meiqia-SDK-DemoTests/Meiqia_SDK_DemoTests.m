//
//  Meiqia_SDK_DemoTests.m
//  Meiqia-SDK-DemoTests
//
//  Created by ijinmao on 15/11/11.
//  Copyright © 2015年 ijinmao. All rights reserved.
//

#import <XCTest/XCTest.h>
#import <CoreText/CoreText.h>
#import <objc/runtime.h>
#import "../../Meiqia-SDK-files/MQChatViewController/Views/MQInputBar/MQInputContentView/MQTabInputContentView.h"
#import "../../Meiqia-SDK-files/MQChatViewController/Views/MQAttributedLabel/MQAttributedLabel.h"
#import "../../Meiqia-SDK-files/MQChatViewController/Categories/NSArray+MQFunctional.h"
#import "../../Meiqia-SDK-files/MQChatViewController/Utils/MQChatFileUtil.h"
#import "../../Meiqia-SDK-files/MQChatViewController/Config/MQChatViewManager.h"
#import "../../Meiqia-SDK-files/MQChatViewController/MessageModels/MQVisialMessageFactory.h"
#import "../../Meiqia-SDK-files/MQChatViewController/TableCells/CellModel/MQProductCardCellModel.h"
#import "../../Meiqia-SDK-files/MQChatViewController/TableCells/CellView/MQProductCardMessageCell.h"
#import "../../Meiqia-SDK-files/MQChatViewController/TableCells/CellModel/MQVideoCellModel.h"
#import "../../Meiqia-SDK-files/MQChatViewController/MessageModels/MQVideoMessage.h"
#import "../../Meiqia-SDK-files/MQChatViewController/Views/MQPullRefreshView/MQRefresh.h"
#import "../../Meiqia-SDK-files/MQChatViewController/Utils/MQChatAudioRecorder.h"
#import "../../Meiqia-SDK-files/MQChatViewController/Vendors/VoiceConvert/MEIQIA_VoiceConverter.h"
#import "../../Meiqia-SDK-files/MQChatViewController/Controllers/MQChatViewService.h"
#import "../../Meiqia-SDK-files/MQChatViewController/MessageModels/MQFileDownloadMessage.h"
#import "../../Meiqia-SDK-files/MQChatViewController/TableCells/CellModel/MQFileDownloadCellModel.h"
#import <MeiQiaSDK/MQMessage.h>
#import <MeiQiaSDK/MQDateUtil.h>
#import <MeiQiaSDK/MQManager.h>
#import <MeiQiaSDK/MQEnterprise.h>

@interface MQInit : NSObject
+ (void)initDB;
+ (void)initDatabaseOfEnterprise:(NSString *)enterpriseId;
@end

@interface MQDataCache : NSObject
@property (nonatomic, copy) NSString *trackId;
@property (nonatomic, copy) NSString *enterpriseId;
@property (nonatomic, copy) NSString *appKey;
@property (nonatomic, copy) NSString *customizedId;
@property (nonatomic, copy) NSString *boundCustomizedTrackId;
@property (nonatomic, assign) BOOL isShowConversation;
@property (nonatomic, assign) BOOL hasConfirmedChatClient;
@property (nonatomic, assign) BOOL didCleanUnreadOnChatExit;
@property (nonatomic, assign) BOOL didHandleChatExit;
+ (instancetype)sharedCache;
+ (void)switchAndSaveMQDataCacheWitchDic:(NSDictionary *)dic;
- (void)bindCustomizedId:(NSString *)customizedId toTrackId:(NSString *)trackId;
- (BOOL)isCustomizedIdBoundToCurrentTrack:(NSString *)customizedId;
- (BOOL)isCurrentClientActivelyInChat;
+ (int64_t)microsecondsFromTimestamp:(NSTimeInterval)timestamp;
+ (NSTimeInterval)lastReadTimeForTrackId:(NSString *)trackId;
+ (void)updateLastReadTime:(NSTimeInterval)timestamp forTrackId:(NSString *)trackId;
+ (NSTimeInterval)initialUnreadQueryTimeForTrackId:(NSString *)trackId;
+ (NSTimeInterval)ensureInitialUnreadQueryTimeForTrackId:(NSString *)trackId;
@end

@interface MQSocketManager : NSObject
@property (nonatomic, weak) id delegate;
@property (nonatomic, assign, readonly) BOOL isSocketOpen;
+ (instancetype)sharedSocket;
- (void)closeSocket;
- (void)handleWebSocketDidReceiveMessage:(NSString *)message;
@end

@interface MQBaseRequest : NSObject
+ (void)GET:(NSString *)URLString header:(NSDictionary *)header parameters:(id)parameters success:(void (^)(id responseObject))success failure:(void (^)(NSError *error))failure;
+ (void)POST:(NSString *)URLString header:(NSDictionary *)header parameters:(id)parameters success:(void (^)(id responseObject))success failure:(void (^)(NSError *error))failure;
+ (void)MQGet:(NSString *)URLString header:(NSDictionary *)header parameters:(NSDictionary *)parameters success:(void (^)(id responseObject))success failure:(void (^)(NSError *error))failure;
+ (void)MQPost:(NSString *)URLString header:(NSDictionary *)header parameters:(NSDictionary *)parameters success:(void (^)(id responseObject))success failure:(void (^)(NSError *error))failure;
@end

@interface MQMessageAPIManager : NSObject
+ (instancetype)sharedManager;
+ (void)sendMessageReadStateWithConversionId:(NSString *)conversionId messageIds:(NSArray *)messageIds action:(NSString *)action complete:(void (^)(BOOL, NSDictionary *))complete;
+ (void)getMessageFromServerWithTrackId:(NSString *)trackId
                           msgCreatedOn:(NSString *)msgCreatedOn
                          messageNumber:(NSInteger)messageNumber
                              ascending:(NSInteger)ascending
                 forCheckingSocketError:(BOOL)isForCheckingSocketError
                                success:(void (^)(NSInteger totalNum, NSArray<MQMessage *> *messagesArray))success
                                failure:(void (^)(NSError *error))failure;
@end

@interface MQConversationAPIManager : NSObject
+ (void)getScheduledConversationWithAction:(void (^)(id, id, id, NSArray<MQMessage *> *, NSError *))block;
+ (void)scheduledConversationWithAction:(void (^)(id, id, id, NSArray<MQMessage *> *, NSError *))block;
@end

@interface MQReadStateCacheManager : NSObject
+ (MQReadStateCacheManager *)defaultManager;
- (void)sendMessageReadStateAckData:(NSDictionary *)data;
- (void)sendCacheDeliveredAck;
- (void)trySendCacheAck;
@end

@interface MQManager (MQInternalTestHook)
+ (void)confirmActiveChatClient;
@end

@interface MQChatViewController (MQInternalTestHook)
- (void)presentUI;
- (BOOL)mq_isLeavingChatHierarchy;
@end

@interface MQTestExitingChatViewController : MQChatViewController
@property (nonatomic, assign) BOOL simulateLeavingHierarchy;
@end

@implementation MQTestExitingChatViewController
- (void)presentUI {
    // 单元测试中由用例按序精确控制访客绑定与上线时机，不触发线上配置请求与弹窗
}
- (BOOL)mq_isLeavingChatHierarchy {
    return self.simulateLeavingHierarchy;
}
@end

typedef void (^MQMockPOSTHandler)(NSString *urlString, id parameters, void (^success)(id), void (^failure)(NSError *));
typedef void (^MQMockServerMessagesHandler)(NSString *trackId, NSString *msgCreatedOn, void (^success)(NSInteger, NSArray<MQMessage *> *), void (^failure)(NSError *));

static MQMockPOSTHandler gMockPOSTHandler = nil;
static MQMockPOSTHandler gMockMQPostHandler = nil;
static MQMockServerMessagesHandler gMockServerMessagesHandler = nil;

@interface MQNetworkIsolationMock : NSObject
@end

@implementation MQNetworkIsolationMock

+ (void)mqtest_GET:(NSString *)URLString header:(NSDictionary *)header parameters:(id)parameters success:(void (^)(id))success failure:(void (^)(NSError *))failure {
    if (success) {
        success(@{});
    }
}

+ (void)mqtest_POST:(NSString *)URLString header:(NSDictionary *)header parameters:(id)parameters success:(void (^)(id))success failure:(void (^)(NSError *))failure {
    if (gMockPOSTHandler) {
        gMockPOSTHandler(URLString, parameters, success, failure);
        return;
    }
    NSDictionary *paramDic = [parameters isKindOfClass:[NSDictionary class]] ? (NSDictionary *)parameters : @{};
    if (success) {
        success(@{@"msg_ids": paramDic[@"msg_ids"] ?: @[]});
    }
}

+ (void)mqtest_MQGet:(NSString *)URLString header:(NSDictionary *)header parameters:(NSDictionary *)parameters success:(void (^)(id))success failure:(void (^)(NSError *))failure {
    if (success) {
        success(@{});
    }
}

+ (void)mqtest_MQPost:(NSString *)URLString header:(NSDictionary *)header parameters:(NSDictionary *)parameters success:(void (^)(id))success failure:(void (^)(NSError *))failure {
    if (gMockMQPostHandler) {
        gMockMQPostHandler(URLString, parameters, success, failure);
        return;
    }
    if (success) {
        success(@{});
    }
}

+ (void)mqtest_getMessageFromServerWithTrackId:(NSString *)trackId
                                  msgCreatedOn:(NSString *)msgCreatedOn
                                 messageNumber:(NSInteger)messageNumber
                                     ascending:(NSInteger)ascending
                        forCheckingSocketError:(BOOL)isForCheckingSocketError
                                       success:(void (^)(NSInteger, NSArray<MQMessage *> *))success
                                       failure:(void (^)(NSError *))failure {
    if (gMockServerMessagesHandler) {
        gMockServerMessagesHandler(trackId, msgCreatedOn, success, failure);
        return;
    }
    if (success) {
        success(0, @[]);
    }
}

+ (void)performWithIsolatedNetwork:(void (^)(void))block {
    Class baseReqMeta = object_getClass([MQBaseRequest class]);
    Class msgApiMeta = object_getClass([MQMessageAPIManager class]);
    Class mockMeta = object_getClass([MQNetworkIsolationMock class]);

    SEL getSel = @selector(GET:header:parameters:success:failure:);
    SEL postSel = @selector(POST:header:parameters:success:failure:);
    SEL mqGetSel = @selector(MQGet:header:parameters:success:failure:);
    SEL mqPostSel = @selector(MQPost:header:parameters:success:failure:);
    SEL fetchSel = @selector(getMessageFromServerWithTrackId:msgCreatedOn:messageNumber:ascending:forCheckingSocketError:success:failure:);

    Method origGet = class_getClassMethod([MQBaseRequest class], getSel);
    Method mockGet = class_getClassMethod([MQNetworkIsolationMock class], @selector(mqtest_GET:header:parameters:success:failure:));
    Method origPost = class_getClassMethod([MQBaseRequest class], postSel);
    Method mockPost = class_getClassMethod([MQNetworkIsolationMock class], @selector(mqtest_POST:header:parameters:success:failure:));
    Method origMQGet = class_getClassMethod([MQBaseRequest class], mqGetSel);
    Method mockMQGet = class_getClassMethod([MQNetworkIsolationMock class], @selector(mqtest_MQGet:header:parameters:success:failure:));
    Method origMQPost = class_getClassMethod([MQBaseRequest class], mqPostSel);
    Method mockMQPost = class_getClassMethod([MQNetworkIsolationMock class], @selector(mqtest_MQPost:header:parameters:success:failure:));
    Method origFetch = class_getClassMethod([MQMessageAPIManager class], fetchSel);
    Method mockFetch = class_getClassMethod([MQNetworkIsolationMock class], @selector(mqtest_getMessageFromServerWithTrackId:msgCreatedOn:messageNumber:ascending:forCheckingSocketError:success:failure:));

    (void)baseReqMeta;
    (void)msgApiMeta;
    (void)mockMeta;

    method_exchangeImplementations(origGet, mockGet);
    method_exchangeImplementations(origPost, mockPost);
    method_exchangeImplementations(origMQGet, mockMQGet);
    method_exchangeImplementations(origMQPost, mockMQPost);
    method_exchangeImplementations(origFetch, mockFetch);
    @try {
        if (block) {
            block();
        }
    } @finally {
        gMockPOSTHandler = nil;
        gMockMQPostHandler = nil;
        gMockServerMessagesHandler = nil;
        method_exchangeImplementations(origFetch, mockFetch);
        method_exchangeImplementations(origMQPost, mockMQPost);
        method_exchangeImplementations(origMQGet, mockMQGet);
        method_exchangeImplementations(origPost, mockPost);
        method_exchangeImplementations(origGet, mockGet);
    }
}

@end

@interface MQMessageDatabaseManager : NSObject
+ (NSArray *)saveMessagesAccordingItsEnterpriseId:(NSArray<MQMessage *> *)messages;
+ (NSArray *)getLocalUnreadMessages;
+ (NSArray *)getLocalUnreadMessagesWithTrackId:(NSString *)trackId;
+ (MQMessage *)queryLastAgentMessage;
+ (void)markAllMessagesAsRead;
@end

@interface MQGrowingTextView (MQEmojiTapTest)
- (void)switchToSystemKeyboardIfNeeded;
@end

@interface MQChatAudioRecorder (MQVoiceUnitTest)
+ (NSUInteger)encodeWAVFileAtPath:(NSString *)wavPath
                  toAMRFileAtPath:(NSString *)amrPath
                      maxDuration:(NSTimeInterval)maxDuration
                      maxFileSize:(NSUInteger)maxFileSize;
@end

@interface MQVoiceRecorderTestSpy : NSObject <MQChatAudioRecorderDelegate>
@property (nonatomic, strong) XCTestExpectation *finishExpectation;
@property (nonatomic, copy) NSString *finishedAMRPath;
@property (nonatomic, assign) NSInteger volumeCallbackCount;
@property (nonatomic, assign) Float32 maxVolume;
@end

@implementation MQVoiceRecorderTestSpy
- (void)didFinishRecordingWithAMRFilePath:(NSString *)filePath {
    self.finishedAMRPath = filePath;
    [self.finishExpectation fulfill];
}
- (void)didUpdateAudioVolume:(Float32)volume {
    self.volumeCallbackCount += 1;
    if (volume > self.maxVolume) {
        self.maxVolume = volume;
    }
}
- (void)didBeginRecording {}
- (void)didEndRecording {}
@end

@interface MQGrowingTextViewTestSpy : NSObject <MQInputContentViewDelegate, MQInputContentViewLayoutDelegate>
@property (nonatomic, copy) NSString *lastReturnedText;
@property (nonatomic, copy) NSString *lastChangedText;
@property (nonatomic, assign) CGFloat lastWillChangeHeight;
@property (nonatomic, assign) CGFloat lastDidChangeHeight;
@property (nonatomic, assign) NSInteger returnCallCount;
@end

@implementation MQGrowingTextViewTestSpy

- (BOOL)inputContentViewShouldReturn:(MQInputContentView *)inputContentView
                             content:(NSString *)content
                          userObject:(NSObject *)object {
    self.lastReturnedText = content;
    self.returnCallCount += 1;
    return YES;
}

- (void)inputContentTextDidChange:(NSString *)newString {
    self.lastChangedText = newString;
}

- (void)inputContentView:(MQInputContentView *)inputContentView willChangeHeight:(CGFloat)height {
    self.lastWillChangeHeight = height;
}

- (void)inputContentView:(MQInputContentView *)inputContentView didChangeHeight:(CGFloat)height {
    self.lastDidChangeHeight = height;
}

@end

@interface Meiqia_SDK_DemoTests : XCTestCase

@end

@implementation Meiqia_SDK_DemoTests

- (void)setUp {
    [super setUp];
    // Put setup code here. This method is called before the invocation of each test method in the class.
}

- (void)tearDown {
    // Put teardown code here. This method is called after the invocation of each test method in the class.
    [super tearDown];
}

- (void)testApplicationDeclaresSceneDelegateInInfoPlist {
    NSDictionary *plist = [NSBundle mainBundle].infoDictionary;
    NSDictionary *sceneManifest = plist[@"UIApplicationSceneManifest"];
    NSDictionary *sceneConfigurations = sceneManifest[@"UISceneConfigurations"];
    NSArray *applicationSessions = sceneConfigurations[@"UIWindowSceneSessionRoleApplication"];
    NSDictionary *firstConfiguration = applicationSessions.firstObject;

    XCTAssertEqualObjects(firstConfiguration[@"UISceneDelegateClassName"], @"SceneDelegate");
}

- (void)testSceneDelegateClassIsAvailable {
    Class sceneDelegateClass = NSClassFromString(@"SceneDelegate");

    XCTAssertNotNil(sceneDelegateClass);
    XCTAssertTrue([sceneDelegateClass conformsToProtocol:@protocol(UIWindowSceneDelegate)]);
}

- (void)testGrowingTextViewAutoHeightCapAndSendReset {
    MQTabInputContentView *contentView = [[MQTabInputContentView alloc] initWithFrame:CGRectMake(0, 0, 375, 216)];
    MQGrowingTextViewTestSpy *spy = [[MQGrowingTextViewTestSpy alloc] init];
    contentView.delegate = spy;
    contentView.layoutDelegate = spy;
    [contentView layoutIfNeeded];

    MQGrowingTextView *textView = contentView.textField;
    XCTAssertNotNil(textView);
    XCTAssertEqualObjects(textView.text, @"");
    XCTAssertFalse([textView hasText]);
    XCTAssertFalse(textView.isScrollable);

    CGFloat singleLineHeight = textView.frame.size.height;
    XCTAssertGreaterThan(singleLineHeight, 28.0);
    XCTAssertLessThan(singleLineHeight, 45.0);
    XCTAssertEqualWithAccuracy(singleLineHeight, textView.minHeight, 0.5);

    // 3 lines should grow height without enabling internal scrolling
    textView.text = @"第一行\n第二行\n第三行";
    CGFloat threeLineHeight = textView.frame.size.height;
    XCTAssertGreaterThan(threeLineHeight, singleLineHeight + 25.0);
    XCTAssertLessThan(threeLineHeight, textView.maxHeight);
    XCTAssertFalse(textView.isScrollable);
    XCTAssertEqualWithAccuracy(spy.lastWillChangeHeight, threeLineHeight, 0.5);
    XCTAssertEqualWithAccuracy(spy.lastDidChangeHeight, threeLineHeight, 0.5);
    XCTAssertEqualObjects(spy.lastChangedText, @"第一行\n第二行\n第三行");

    // 10 lines should cap at maxNumberOfLines (8 lines) and enable internal scrolling
    textView.text = @"1\n2\n3\n4\n5\n6\n7\n8\n9\n10";
    CGFloat cappedHeight = textView.frame.size.height;
    XCTAssertEqualWithAccuracy(cappedHeight, textView.maxHeight, 0.5);
    XCTAssertTrue(textView.isScrollable);

    // Pressing Return/Send ("\n") should send trimmed non-empty content, clear text, suppress "\n", and shrink back to 1 line
    BOOL shouldInsertNewline = [textView textView:textView.internalTextView
                          shouldChangeTextInRange:NSMakeRange(textView.text.length, 0)
                                  replacementText:@"\n"];
    XCTAssertFalse(shouldInsertNewline);
    XCTAssertEqual(spy.returnCallCount, 1);
    XCTAssertEqualObjects(spy.lastReturnedText, @"1\n2\n3\n4\n5\n6\n7\n8\n9\n10");
    XCTAssertEqualObjects(textView.text, @"");
    XCTAssertFalse(textView.isScrollable);
    XCTAssertEqualWithAccuracy(textView.frame.size.height, singleLineHeight, 0.5);
}

- (void)testEmojiCursorFocusMidTextInsertionDeletionAndInputViewReset {
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 375, 667)];
    UIViewController *vc = [[UIViewController alloc] init];
    window.rootViewController = vc;
    [window makeKeyAndVisible];

    MQTabInputContentView *contentView = [[MQTabInputContentView alloc] initWithFrame:CGRectMake(0, 500, 375, 40)];
    MQGrowingTextViewTestSpy *spy = [[MQGrowingTextViewTestSpy alloc] init];
    contentView.delegate = spy;
    [vc.view addSubview:contentView];
    [vc.view layoutIfNeeded];

    MQGrowingTextView *textView = contentView.textField;
    textView.text = @"你好世界";

    // Simulate focusing textView with cursor placed in the middle: "你好|世界"
    UIView *mockEmojiPanel = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 375, 260)];
    textView.inputView = mockEmojiPanel;
    XCTAssertTrue([textView becomeFirstResponder]);
    XCTAssertTrue(textView.isFirstResponder);
    XCTAssertEqual(textView.inputView, mockEmojiPanel);

    textView.selectedRange = NSMakeRange(2, 0);
    [textView insertTextAtCursor:@"😀"];
    XCTAssertEqualObjects(textView.text, @"你好😀世界");
    XCTAssertEqual(textView.selectedRange.location, 4); // "😀" is 2 UTF-16 code units
    XCTAssertEqual(textView.selectedRange.length, 0);

    // Insert complex ZWJ emoji right after "😀": "你好😀👨‍👩‍👧‍👦|世界"
    NSString *zwjFamily = @"👨‍👩‍👧‍👦";
    [textView insertTextAtCursor:zwjFamily];
    XCTAssertEqualObjects(textView.text, @"你好😀👨‍👩‍👧‍👦世界");
    XCTAssertEqual(textView.selectedRange.location, 4 + zwjFamily.length);

    // Delete backward at cursor should remove the entire ZWJ emoji in one tap, not tear it nor delete "界" at the end
    [textView deleteBackwardAtCursor];
    XCTAssertEqualObjects(textView.text, @"你好😀世界");
    XCTAssertEqual(textView.selectedRange.location, 4);

    // Delete backward again removes "😀", leaving cursor at "你好|世界"
    [textView deleteBackwardAtCursor];
    XCTAssertEqualObjects(textView.text, @"你好世界");
    XCTAssertEqual(textView.selectedRange.location, 2);

    // Replacing a highlighted selection "好世" with "🎉"
    textView.selectedRange = NSMakeRange(1, 2);
    [textView insertTextAtCursor:@"🎉"];
    XCTAssertEqualObjects(textView.text, @"你🎉界");
    XCTAssertEqual(textView.selectedRange.location, 1 + @"🎉".length);
    XCTAssertEqualObjects(spy.lastChangedText, @"你🎉界");

    // Tapping the input box while custom emoji inputView is active should switch back to system keyboard (inputView == nil)
    // while keeping firstResponder and current cursor position intact
    textView.inputView = mockEmojiPanel;
    XCTAssertTrue(textView.isFirstResponder);
    XCTAssertEqual(textView.inputView, mockEmojiPanel);
    NSRange cursorBeforeTap = textView.selectedRange;
    [textView switchToSystemKeyboardIfNeeded];
    XCTAssertNil(textView.inputView);
    XCTAssertTrue(textView.isFirstResponder);
    XCTAssertEqual(textView.selectedRange.location, cursorBeforeTap.location);

    // Ending editing should automatically reset custom inputView to nil so next tap opens system keyboard
    textView.inputView = mockEmojiPanel;
    XCTAssertTrue([textView resignFirstResponder]);
    XCTAssertFalse(textView.isFirstResponder);
    XCTAssertNil(textView.inputView);
}

- (void)testAttributedLabelSingleLineCJKSpacingColorNormalizationAndLinks {
    MQAttributedLabel *label = [[MQAttributedLabel alloc] initWithFrame:CGRectZero];
    label.numberOfLines = 0;

    UIFont *font = [UIFont systemFontOfSize:16.0];
    NSMutableParagraphStyle *style = [[NSMutableParagraphStyle alloc] init];
    style.lineSpacing = 6.0;
    style.lineBreakMode = NSLineBreakByWordWrapping;

    NSDictionary *ctColorAttrs = @{
        NSFontAttributeName : font,
        NSParagraphStyleAttributeName : style,
        (__bridge NSString *)kCTForegroundColorAttributeName : (__bridge id)[UIColor whiteColor].CGColor
    };

    // 1) Single-line CJK should not have extra 6pt trailing lineSpacing
    NSAttributedString *oneLineCJK = [[NSAttributedString alloc] initWithString:@"你好世界" attributes:ctColorAttrs];
    label.attributedText = oneLineCJK;
    CGSize oneLineSize = [label sizeThatFits:CGSizeMake(240.0, CGFLOAT_MAX)];
    XCTAssertLessThanOrEqual(oneLineSize.height, ceil(font.lineHeight) + 1.0);

    // CoreText CGColorRef foreground attribute should be normalized into UIKit NSForegroundColorAttributeName
    UIColor *renderedColor = [label.attributedText attribute:NSForegroundColorAttributeName atIndex:0 effectiveRange:nil];
    XCTAssertNotNil(renderedColor);

    // 2) Multi-line CJK should preserve 6pt lineSpacing between lines
    NSAttributedString *twoLineCJK = [[NSAttributedString alloc] initWithString:@"第一行内容\n第二行内容" attributes:ctColorAttrs];
    label.attributedText = twoLineCJK;
    CGSize twoLineSize = [label sizeThatFits:CGSizeMake(240.0, CGFLOAT_MAX)];
    XCTAssertGreaterThanOrEqual(twoLineSize.height, ceil(font.lineHeight * 2.0 + 6.0) - 1.0);

    // 3) Manual URL / Phone / Email link hit-testing & cell reuse cleanup
    NSString *msg = @"联系客服 https://meiqia.com 或拨打 13800138000 邮箱 test@meiqia.com";
    NSAttributedString *msgAttr = [[NSAttributedString alloc] initWithString:msg attributes:@{
        NSFontAttributeName : font,
        NSParagraphStyleAttributeName : style,
        NSForegroundColorAttributeName : [UIColor blackColor]
    }];
    label.attributedText = msgAttr;
    CGSize msgSize = [label sizeThatFits:CGSizeMake(240.0, CGFLOAT_MAX)];
    label.frame = CGRectMake(0, 0, msgSize.width, msgSize.height);

    NSRange urlRange = [msg rangeOfString:@"https://meiqia.com"];
    NSRange phoneRange = [msg rangeOfString:@"13800138000"];
    NSRange emailRange = [msg rangeOfString:@"test@meiqia.com"];
    [label addLinkToURL:[NSURL URLWithString:@"https://meiqia.com"] withRange:urlRange];
    [label addLinkToPhoneNumber:@"13800138000" withRange:phoneRange];
    [label addLinkToTransitInformation:@{@"email" : @"test@meiqia.com"} withRange:emailRange];

    // Non-link prefix "联" at top-left should NOT match a link
    XCTAssertFalse([label containslinkAtPoint:CGPointMake(4.0, 8.0)]);

    // Find a hit point inside the URL link glyph range via scanning the first line
    BOOL foundLinkHit = NO;
    for (CGFloat x = 40.0; x < msgSize.width; x += 8.0) {
        if ([label containslinkAtPoint:CGPointMake(x, 10.0)]) {
            foundLinkHit = YES;
            break;
        }
    }
    XCTAssertTrue(foundLinkHit);

    // Reusing the label with new plain text must clear old links
    label.attributedText = [[NSAttributedString alloc] initWithString:@"普通纯文本消息没有任何链接" attributes:@{NSFontAttributeName : font}];
    for (CGFloat x = 4.0; x < msgSize.width; x += 12.0) {
        XCTAssertFalse([label containslinkAtPoint:CGPointMake(x, 10.0)]);
    }

    // 4) Auto link detection via enabledTextCheckingTypes (used by MQBotHighMenuCell)
    MQAttributedLabel *autoLabel = [[MQAttributedLabel alloc] initWithFrame:CGRectMake(0, 0, 260, 30)];
    autoLabel.numberOfLines = 0;
    autoLabel.enabledTextCheckingTypes = NSTextCheckingTypeLink;
    autoLabel.text = @"官网 https://www.meiqia.com";
    BOOL foundAutoLink = NO;
    for (CGFloat x = 35.0; x < 220.0; x += 10.0) {
        if ([autoLabel containslinkAtPoint:CGPointMake(x, 15.0)]) {
            foundAutoLink = YES;
            break;
        }
    }
    XCTAssertTrue(foundAutoLink);
}

- (void)testEarliestDateReduceAndDeterministicCacheDigest {
    NSDate *t1 = [NSDate dateWithTimeIntervalSince1970:1700000300];
    NSDate *t2 = [NSDate dateWithTimeIntervalSince1970:1700000100]; // earliest
    NSDate *t3 = [NSDate dateWithTimeIntervalSince1970:1700000200];
    NSArray<NSDate *> *dates = @[t1, t2, t3];

    NSDate *earliest = [dates reduce:dates.firstObject step:^id(NSDate *current, NSDate *element) {
        return [current compare:element] == NSOrderedDescending ? element : current;
    }];
    XCTAssertEqualObjects(earliest, t2);

    NSString *pathA = [MQChatFileUtil getVideoCachePathWithServerUrl:@"https://meiqia.com/video/sample.mp4"];
    NSString *pathB = [MQChatFileUtil getVideoCachePathWithServerUrl:@"https://meiqia.com/video/sample.mp4"];
    NSString *pathC = [MQChatFileUtil getVideoCachePathWithServerUrl:@"https://meiqia.com/video/other.mp4"];
    XCTAssertEqualObjects(pathA.lastPathComponent, @"36b7810c199aa756fbf523e602ee5ef3.mp4");
    XCTAssertEqualObjects(pathA, pathB);
    XCTAssertNotEqualObjects(pathA, pathC);
    XCTAssertNil([MQChatFileUtil getVideoCachePathWithServerUrl:nil]);
    XCTAssertNil([MQChatFileUtil getVideoCachePathWithServerUrl:@""]);

    // Updating media server path after upload must sync both videoServerPath and MD5 local videoPath
    MQVideoMessage *videoMsg = [[MQVideoMessage alloc] init];
    videoMsg.videoPath = @"/tmp/local_unsent.mov";
    MQVideoCellModel *videoCellModel = [[MQVideoCellModel alloc] initCellModelWithMessage:videoMsg cellWidth:375.0 delegate:nil];
    XCTAssertNil(videoCellModel.videoServerPath);
    [videoCellModel updateMediaServerPath:@"https://meiqia.com/video/sample.mp4"];
    XCTAssertEqualObjects(videoCellModel.videoServerPath, @"https://meiqia.com/video/sample.mp4");
    XCTAssertEqualObjects(videoCellModel.videoPath, pathA);
    XCTAssertEqualObjects(videoMsg.videoUrl, @"https://meiqia.com/video/sample.mp4");
    XCTAssertEqualObjects(videoMsg.videoPath, pathA);
}

- (void)testProductCardTapCallbackFullPayloadIsolationAndLegacyCompatibility {
    MQChatViewConfig *config = [MQChatViewConfig sharedConfig];
    [config setConfigToDefault];

    // 1) Parse hybrid product_card JSON via MQVisialMessageFactory (including extra server field sku_id)
    MQMessage *rawMsg = [[MQMessage alloc] init];
    rawMsg.messageId = @"msg_card_1001";
    rawMsg.conversationId = @"conv_9001";
    rawMsg.contentType = MQMessageContentTypeHybrid;
    rawMsg.fromType = MQMessageFromTypeAgent;
    rawMsg.content = @"[{\"type\":\"product_card\",\"body\":{\"pic_url\":\"https://meiqia.com/item.png\",\"title\":\"旗舰耳机\",\"description\":\"主动降噪蓝牙耳机\",\"product_url\":\"https://meiqia.com/products/1001\",\"sales_count\":2580,\"sku_id\":\"SKU_BLACK_01\"}}]";

    MQVisialMessageFactory *factory = [[MQVisialMessageFactory alloc] init];
    MQBaseMessage *parsed = [factory createMessage:rawMsg];
    XCTAssertTrue([parsed isKindOfClass:[MQProductCardMessage class]]);
    MQProductCardMessage *productCard = (MQProductCardMessage *)parsed;

    // Update messageId via MQProductCardCellModel to verify cellModel keeps message metadata synced
    MQProductCardCellModel *cellModel = [[MQProductCardCellModel alloc] initCellModelWithMessage:productCard cellWidth:375.0 delegate:nil];
    [cellModel updateCellMessageId:@"msg_card_1002"];
    XCTAssertEqualObjects(cellModel.message.messageId, @"msg_card_1002");

    // 2) setProductCardTapCallback receives full MQProductCardMessage, takes precedence over legacy callback,
    //    and does NOT intercept ordinary text links when setLinkTapCallback is not set!
    MQChatViewManager *manager = [[MQChatViewManager alloc] init];
    __block MQProductCardMessage *capturedCard = nil;
    __block NSInteger legacyCallCount = 0;

    [manager didTapProductCard:^(NSString *productUrl) {
        legacyCallCount += 1;
    }];
    [manager setProductCardTapCallback:^(MQProductCardMessage *card) {
        capturedCard = card;
    }];

    XCTAssertFalse([config interceptTextLinkTapWithURL:[NSURL URLWithString:@"https://meiqia.com"] messageId:@"m_link"]);

    [config handleProductCardTapWithMessage:cellModel.message];
    XCTAssertNotNil(capturedCard);
    XCTAssertEqual(capturedCard, productCard);
    XCTAssertEqualObjects(capturedCard.messageId, @"msg_card_1002");
    XCTAssertEqualObjects(capturedCard.conversionId, @"conv_9001");
    XCTAssertEqualObjects(capturedCard.title, @"旗舰耳机");
    XCTAssertEqualObjects(capturedCard.desc, @"主动降噪蓝牙耳机");
    XCTAssertEqualObjects(capturedCard.pictureUrl, @"https://meiqia.com/item.png");
    XCTAssertEqualObjects(capturedCard.productUrl, @"https://meiqia.com/products/1001");
    XCTAssertEqual(capturedCard.salesCount, 2580);
    XCTAssertEqualObjects(capturedCard.rawCardData[@"sku_id"], @"SKU_BLACK_01");
    XCTAssertEqualObjects([capturedCard cardDictionary][@"sku_id"], @"SKU_BLACK_01");
    XCTAssertEqual(legacyCallCount, 0);

    // 3) Legacy didTapProductCard fallback still works when setProductCardTapCallback is not configured (including nil URL safety)
    [config setConfigToDefault];
    __block NSString *capturedLegacyUrl = nil;
    [manager didTapProductCard:^(NSString *productUrl) {
        capturedLegacyUrl = productUrl;
    }];
    [config handleProductCardTapWithMessage:productCard];
    XCTAssertEqualObjects(capturedLegacyUrl, @"https://meiqia.com/products/1001");

    MQProductCardMessage *nilUrlCard = [[MQProductCardMessage alloc] initWithPictureUrl:nil title:@"无链接商品" description:nil productUrl:nil andSalesCount:0];
    [config handleProductCardTapWithMessage:nilUrlCard];
    XCTAssertEqualObjects(capturedLegacyUrl, @"");

    [config setConfigToDefault];
}

- (void)testLinkTapCallbackInterceptionAcrossTextWebBottomTagsAndIsolation {
    MQChatViewConfig *config = [MQChatViewConfig sharedConfig];
    [config setConfigToDefault];

    // Without linkTapCallback configured, text link tap is NOT intercepted (keeps default ActionSheet)
    XCTAssertFalse([config interceptTextLinkTapWithURL:[NSURL URLWithString:@"https://meiqia.com"] messageId:@"m1"]);

    MQChatViewManager *manager = [[MQChatViewManager alloc] init];
    NSMutableArray<NSString *> *tappedUrls = [NSMutableArray array];
    [manager setLinkTapCallback:^(NSString *url) {
        [tappedUrls addObject:url];
    }];

    // Setting setLinkTapCallback does NOT affect product card callbacks
    XCTAssertNil(config.productCardTapCallback);
    XCTAssertNil(config.productCardCallBack);

    // 1) Plain-text link: tel/mailto/sms schemes are not intercepted as web links
    XCTAssertFalse([config interceptTextLinkTapWithURL:[NSURL URLWithString:@"tel://13800138000"] messageId:@"m_tel"]);
    XCTAssertFalse([config interceptTextLinkTapWithURL:[NSURL URLWithString:@"mailto://support@meiqia.com"] messageId:@"m_mail"]);
    XCTAssertEqual(tappedUrls.count, 0);

    // 2) Plain-text link: scheme-less domain normalizes to http://, custom scheme stays intact
    XCTAssertTrue([config interceptTextLinkTapWithURL:[NSURL URLWithString:@"www.meiqia.com/help"] messageId:@"m_text_1"]);
    XCTAssertEqual(tappedUrls.count, 1);
    XCTAssertEqualObjects(tappedUrls.lastObject, @"http://www.meiqia.com/help");

    XCTAssertTrue([config interceptTextLinkTapWithURL:[NSURL URLWithString:@"myapp://goods/detail?id=88"] messageId:@"m_text_2"]);
    XCTAssertEqual(tappedUrls.count, 2);
    XCTAssertEqualObjects(tappedUrls.lastObject, @"myapp://goods/detail?id=88");

    // 3) Rich-text WebView link tap & Bottom operation tag link tap
    [config handleWebLinkTapWithURL:[NSURL URLWithString:@"meiqia.com/docs"] messageId:@"m_web_1"];
    XCTAssertEqual(tappedUrls.count, 3);
    XCTAssertEqualObjects(tappedUrls.lastObject, @"https://meiqia.com/docs");

    [config handleBottomTagLinkTapWithValue:@"https://meiqia.com/promo" messageId:@"m_tag_1"];
    XCTAssertEqual(tappedUrls.count, 4);
    XCTAssertEqualObjects(tappedUrls.lastObject, @"https://meiqia.com/promo");

    [config setConfigToDefault];
    XCTAssertNil(config.linkTapCallback);
    XCTAssertNil(config.productCardTapCallback);
}

- (void)testPullRefreshUsesNativeRefreshControlAndTableHeaderWhenEnded {
    MQChatTableView *tableView = [[MQChatTableView alloc] initWithFrame:CGRectMake(0, 0, 390, 700) style:UITableViewStylePlain];

    __block NSInteger triggerCount = 0;
    [tableView setupPullRefreshWithAction:^{
        triggerCount += 1;
    }];
    [tableView.refreshView setText:@"没有更多消息啦~" forStatus:MQRefreshStatusEnd];

    // 1) Uses native UIRefreshControl; refreshView is NOT added at negative Y and tableHeaderView is nil initially
    XCTAssertNotNil(tableView.refreshControl);
    XCTAssertNil(tableView.refreshView.superview);
    XCTAssertNil(tableView.tableHeaderView);
    XCTAssertEqual(tableView.refreshView.status, MQRefreshStatusNormal);

    // 2) Pulling triggers UIControlEventValueChanged -> enters Loading and invokes action once
    [tableView.refreshControl sendActionsForControlEvents:UIControlEventValueChanged];
    XCTAssertEqual(triggerCount, 1);
    XCTAssertEqual(tableView.refreshView.status, MQRefreshStatusLoading);

    // Duplicate trigger while loading is ignored
    [tableView.refreshControl sendActionsForControlEvents:UIControlEventValueChanged];
    XCTAssertEqual(triggerCount, 1);

    // 3) Stopping ends refreshing and returns to Normal
    __block BOOL stopCompleted = NO;
    [tableView stopAnimationCompletion:^{
        stopCompleted = YES;
    }];
    XCTAssertTrue(stopCompleted);
    XCTAssertFalse(tableView.refreshControl.isRefreshing);
    XCTAssertEqual(tableView.refreshView.status, MQRefreshStatusNormal);

    // 4) Load ended removes refreshControl and displays refreshView cleanly inside tableHeaderView (y >= 0)
    [tableView setLoadEnded];
    XCTAssertNil(tableView.refreshControl);
    XCTAssertEqual(tableView.refreshView.status, MQRefreshStatusEnd);
    XCTAssertEqual(tableView.tableHeaderView, tableView.refreshView);
    XCTAssertGreaterThanOrEqual(CGRectGetMinY(tableView.tableHeaderView.frame), 0.0);
    XCTAssertEqualWithAccuracy(CGRectGetHeight(tableView.tableHeaderView.frame), 44.0, 0.5);

    // Verify no-more-messages text is shown in label
    UILabel *label = nil;
    for (UIView *subview in tableView.refreshView.subviews) {
        if ([subview isKindOfClass:[UILabel class]]) {
            label = (UILabel *)subview;
            break;
        }
    }
    XCTAssertNotNil(label);
    XCTAssertEqualObjects(label.text, @"没有更多消息啦~");

    // 5) Further startAnimation calls after load ended are ignored
    [tableView startAnimation];
    XCTAssertEqual(triggerCount, 1);
}

- (void)testVoiceWAVWithFillerChunkEncodesToAMRAndDecodesWithAccurateDuration {
    NSString *uuid = [NSUUID UUID].UUIDString;
    NSString *wavPath = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"mq_test_in_%@.wav", uuid]];
    NSString *amrPath = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"mq_test_out_%@.amr", uuid]];
    NSString *decodedWavPath = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"mq_test_dec_%@.wav", uuid]];
    NSString *emptyAmrPath = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"mq_test_empty_%@.amr", uuid]];
    NSString *emptyDecPath = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"mq_test_empty_dec_%@.wav", uuid]];

    // Build a 3.0s 8kHz 16-bit mono WAV containing a 4060-byte FLLR chunk (matching AVAudioRecorder layout)
    const uint32_t sampleRate = 8000;
    const uint32_t totalSamples = sampleRate * 3;
    const uint32_t pcmBytesLen = totalSamples * 2;
    const uint32_t fillerLen = 4052;
    uint32_t riffSize = 4 + (8 + 16) + (8 + fillerLen) + (8 + pcmBytesLen);

    NSMutableData *wav = [NSMutableData dataWithCapacity:8 + riffSize];
    [wav appendBytes:"RIFF" length:4];
    [wav appendBytes:&riffSize length:4];
    [wav appendBytes:"WAVE" length:4];

    // fmt chunk
    uint32_t fmtSize = 16;
    uint16_t audioFormat = 1, numChannels = 1, blockAlign = 2, bitsPerSample = 16;
    uint32_t byteRate = sampleRate * blockAlign;
    [wav appendBytes:"fmt " length:4];
    [wav appendBytes:&fmtSize length:4];
    [wav appendBytes:&audioFormat length:2];
    [wav appendBytes:&numChannels length:2];
    [wav appendBytes:&sampleRate length:4];
    [wav appendBytes:&byteRate length:4];
    [wav appendBytes:&blockAlign length:2];
    [wav appendBytes:&bitsPerSample length:2];

    // FLLR chunk (AVAudioRecorder inserts FLLR before data)
    [wav appendBytes:"FLLR" length:4];
    [wav appendBytes:&fillerLen length:4];
    [wav increaseLengthBy:fillerLen];

    // data chunk with 440Hz sine wave
    [wav appendBytes:"data" length:4];
    [wav appendBytes:&pcmBytesLen length:4];
    NSMutableData *pcm = [NSMutableData dataWithLength:pcmBytesLen];
    int16_t *samples = (int16_t *)pcm.mutableBytes;
    for (uint32_t i = 0; i < totalSamples; i++) {
        samples[i] = (int16_t)(sin(2.0 * M_PI * 440.0 * i / (double)sampleRate) * 16000.0);
    }
    [wav appendData:pcm];
    XCTAssertTrue([wav writeToFile:wavPath atomically:YES]);

    // 1) Encode WAV -> AMR (MR515, 50 frames/sec => 150 frames for 3.0s)
    NSUInteger frames = [MQChatAudioRecorder encodeWAVFileAtPath:wavPath
                                                 toAMRFileAtPath:amrPath
                                                     maxDuration:60.0
                                                     maxFileSize:1024 * 256];
    XCTAssertEqual(frames, 150);

    // 2) Decode AMR -> WAV and verify accurate 3.0s duration (not 1s)
    int decRet = [MEIQIA_VoiceConverter amrToWav:amrPath wavSavePath:decodedWavPath];
    XCTAssertEqual(decRet, 1);
    NSData *decodedWav = [NSData dataWithContentsOfFile:decodedWavPath];
    XCTAssertGreaterThan(decodedWav.length, 40000);
    NSTimeInterval duration = [MQChatFileUtil getAudioDurationWithData:decodedWav];
    XCTAssertEqualWithAccuracy(duration, 3.0, 0.1);

    // 3) Empty AMR (header only, 0 frames) must fail cleanly instead of decoding a fake 1-frame WAV
    NSData *emptyAmr = [NSData dataWithBytes:"#!AMR\n" length:6];
    XCTAssertTrue([emptyAmr writeToFile:emptyAmrPath atomically:YES]);
    XCTAssertEqual([MEIQIA_VoiceConverter amrToWav:emptyAmrPath wavSavePath:emptyDecPath], 0);

    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *path in @[wavPath, amrPath, decodedWavPath, emptyAmrPath, emptyDecPath]) {
        [fm removeItemAtPath:path error:nil];
    }
}

- (void)testChatAudioRecorderCapturesRealDurationAndMeterUpdates {
    MQChatAudioRecorder *recorder = [[MQChatAudioRecorder alloc] initWithMaxRecordDuration:10.0];
    MQVoiceRecorderTestSpy *spy = [[MQVoiceRecorderTestSpy alloc] init];
    spy.finishExpectation = [self expectationWithDescription:@"AMR voice recording finished"];
    recorder.delegate = spy;

    [recorder beginRecording];
    XCTAssertTrue([recorder isRecording]);

    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.6]];
    [recorder finishRecording];
    XCTAssertFalse([recorder isRecording]);

    [self waitForExpectations:@[spy.finishExpectation] timeout:5.0];

    XCTAssertGreaterThan(spy.volumeCallbackCount, 5);
    XCTAssertNotNil(spy.finishedAMRPath);

    NSString *decodedWavPath = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"mq_live_dec_%@.wav", [NSUUID UUID].UUIDString]];
    XCTAssertEqual([MEIQIA_VoiceConverter amrToWav:spy.finishedAMRPath wavSavePath:decodedWavPath], 1);
    NSData *decodedWav = [NSData dataWithContentsOfFile:decodedWavPath];
    NSTimeInterval duration = [MQChatFileUtil getAudioDurationWithData:decodedWav];
    XCTAssertGreaterThanOrEqual(duration, 1.2);
    XCTAssertLessThanOrEqual(duration, 2.5);

    [[NSFileManager defaultManager] removeItemAtPath:decodedWavPath error:nil];
}

- (void)testISO8601DateParsingPrecisionAndPendingSwitchGuard {
    // 1) 微秒精度与整秒 ISO8601 解析
    NSDate *microDate = [MQDateUtil convertToUtcDateFromUTCDateString:@"2026-12-16T01:20:24.856916Z"];
    XCTAssertEqualObjects([MQDateUtil iso8601StringFromUTCDate:microDate], @"2026-12-16T01:20:24.856916");

    NSDate *noZDate = [MQDateUtil convertToUtcDateFromUTCDateString:@"2026-12-16T01:20:24.856916"];
    XCTAssertEqualWithAccuracy(noZDate.timeIntervalSince1970, microDate.timeIntervalSince1970, 1e-6);

    NSDate *spaceDate = [MQDateUtil convertToUtcDateFromUTCDateString:@"2026-12-16 01:20:24.856916"];
    XCTAssertEqualWithAccuracy(spaceDate.timeIntervalSince1970, microDate.timeIntervalSince1970, 1e-6);

    NSDate *offsetDate = [MQDateUtil convertToUtcDateFromUTCDateString:@"2026-12-16T09:20:24.856916+08:00"];
    XCTAssertEqualWithAccuracy(offsetDate.timeIntervalSince1970, microDate.timeIntervalSince1970, 1e-6);

    NSDate *wholeDate = [MQDateUtil convertToUtcDateFromUTCDateString:@"2026-12-16T01:20:24Z"];
    XCTAssertGreaterThan(wholeDate.timeIntervalSince1970, 1700000000.0);
    XCTAssertEqualObjects([MQDateUtil iso8601StringFromUTCDate:wholeDate], @"2026-12-16T01:20:24.000000");

    NSDate *carryDate = [NSDate dateWithTimeIntervalSince1970:wholeDate.timeIntervalSince1970 + 0.9999999];
    XCTAssertEqualObjects([MQDateUtil iso8601StringFromUTCDate:carryDate], @"2026-12-16T01:20:25.000000");

    // 非法秒数 01:20:60 应严格拒绝返回 nil，不应归一化为 01:21:00
    XCTAssertNil([MQDateUtil convertISODateFromDateString:@"2026-12-16T01:20:60Z"]);
    XCTAssertNil([MQDateUtil tryParseUTCDateString:@"2026-12-16T01:20:60Z"]);
    XCTAssertNil([MQDateUtil convertISODateFromDateString:@"invalid-date"]);
    NSDate *fallbackDate = [MQDateUtil convertToUtcDateFromUTCDateString:@""];
    XCTAssertEqualWithAccuracy(fallbackDate.timeIntervalSince1970, [[NSDate date] timeIntervalSince1970], 2.0);

    // 2) 空 expire_at 文件消息仍应标记为已过期，不受当前时间兜底影响
    MQFileDownloadMessage *fileMsg = [[MQFileDownloadMessage alloc] initWithDictionary:@{
        @"filename": @"a.pdf",
        @"size": @1024,
        @"expire_at": @""
    }];
    XCTAssertEqualWithAccuracy(fileMsg.expireDate.timeIntervalSince1970, 0.0, 1e-6);
    MQFileDownloadCellModel *fileCellModel = [[MQFileDownloadCellModel alloc] initCellModelWithMessage:fileMsg cellWidth:375.0 delegate:nil];
    XCTAssertTrue(fileCellModel.isExpired);

    // 3) 配置了尚未切换完成的 customizedId 时，hasPendingClientSwitch 应为 YES，保护旧账号不被误清
    MQChatViewService *service = [[MQChatViewService alloc] initWithDelegate:nil errorDelegate:nil];
    [MQChatViewConfig sharedConfig].customizedId = @"pending_switch_user_id";
    XCTAssertTrue([service hasPendingClientSwitch]);
    [[MQChatViewConfig sharedConfig] setConfigToDefault];
}

- (void)testUnreadClearingWatermarkAndSameSecondFreshUnread {
    NSString *entId = [NSString stringWithFormat:@"ent_test_%@", [NSUUID UUID].UUIDString];
    NSString *trackA = [NSString stringWithFormat:@"track_A_%@", [NSUUID UUID].UUIDString];
    NSString *trackB = [NSString stringWithFormat:@"track_B_%@", [NSUUID UUID].UUIDString];

    [MQDataCache sharedCache].enterpriseId = entId;
    [MQInit initDB];
    [MQInit initDatabaseOfEnterprise:entId];

    [MQDataCache sharedCache].trackId = trackA;
    [MQDataCache sharedCache].isShowConversation = NO;
    [MQDataCache sharedCache].hasConfirmedChatClient = NO;

    MQMessage *agentUnread = [[MQMessage alloc] initWithDictionary:@{
        @"id": [NSString stringWithFormat:@"msg_a1_%@", [NSUUID UUID].UUIDString],
        @"track_id": trackA,
        @"enterprise_id": entId,
        @"from_type": @"agent",
        @"type": @"message",
        @"action": @"message",
        @"content": @"客服整秒消息",
        @"created_on": @"2026-12-16T01:20:24Z",
        @"read_status": @1
    }];
    MQMessage *botUnread = [[MQMessage alloc] initWithDictionary:@{
        @"id": [NSString stringWithFormat:@"msg_b1_%@", [NSUUID UUID].UUIDString],
        @"track_id": trackA,
        @"enterprise_id": entId,
        @"from_type": @"bot",
        @"type": @"message",
        @"action": @"message",
        @"content": @"机器人微秒消息",
        @"created_on": @"2026-12-16T01:20:24.856916Z",
        @"read_status": @2
    }];
    MQMessage *serverAlreadyRead = [[MQMessage alloc] initWithDictionary:@{
        @"id": [NSString stringWithFormat:@"msg_r3_%@", [NSUUID UUID].UUIDString],
        @"track_id": trackA,
        @"enterprise_id": entId,
        @"from_type": @"agent",
        @"type": @"message",
        @"action": @"message",
        @"content": @"服务端已读",
        @"created_on": @"2026-12-16T01:20:20.100000Z",
        @"read_status": @3
    }];
    MQMessage *withdrawnMsg = [[MQMessage alloc] initWithDictionary:@{
        @"id": [NSString stringWithFormat:@"msg_w1_%@", [NSUUID UUID].UUIDString],
        @"track_id": trackA,
        @"enterprise_id": entId,
        @"from_type": @"agent",
        @"type": @"message",
        @"action": @"message",
        @"content": @"已撤回消息",
        @"created_on": @"2026-12-16T01:20:21.100000Z",
        @"extra": @{@"is_withdrawn": @YES}
    }];
    MQMessage *clientOwnMsg = [[MQMessage alloc] initWithDictionary:@{
        @"id": [NSString stringWithFormat:@"msg_c1_%@", [NSUUID UUID].UUIDString],
        @"track_id": trackA,
        @"enterprise_id": entId,
        @"from_type": @"client",
        @"type": @"message",
        @"action": @"message",
        @"content": @"顾客自己发的消息",
        @"created_on": @"2026-12-16T01:20:22.100000Z",
        @"read_status": @1
    }];
    MQMessage *otherTrackUnread = [[MQMessage alloc] initWithDictionary:@{
        @"id": [NSString stringWithFormat:@"msg_other_%@", [NSUUID UUID].UUIDString],
        @"track_id": trackB,
        @"enterprise_id": entId,
        @"from_type": @"agent",
        @"type": @"message",
        @"action": @"message",
        @"content": @"账号B未读",
        @"created_on": @"2026-12-16T01:20:25.000000Z",
        @"read_status": @1
    }];

    XCTAssertTrue(serverAlreadyRead.isRead);
    XCTAssertTrue(withdrawnMsg.isRead);
    XCTAssertTrue(clientOwnMsg.isRead);
    XCTAssertFalse(agentUnread.isRead);
    XCTAssertFalse(botUnread.isRead);

    [MQMessageDatabaseManager saveMessagesAccordingItsEnterpriseId:@[
        agentUnread, botUnread, serverAlreadyRead, withdrawnMsg, clientOwnMsg, otherTrackUnread
    ]];

    // queryLastAgentMessage 应命中当前 trackA 最新的 bot 消息，且不串号到 trackB
    MQMessage *lastNonClient = [MQMessageDatabaseManager queryLastAgentMessage];
    XCTAssertEqualObjects(lastNonClient.messageId, botUnread.messageId);
    XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessages].count, 2);

    // 模拟配置了待切换的新账号但尚未完成切换就退出：旧账号 trackA 未读不应被误清
    MQChatViewService *service = [[MQChatViewService alloc] initWithDelegate:nil errorDelegate:nil];
    [MQChatViewConfig sharedConfig].customizedId = @"pending_user_B";
    [service markCurrentClientMessagesAsReadIfNeeded];
    XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessages].count, 2);
    [[MQChatViewConfig sharedConfig] setConfigToDefault];

    // 模拟正常打开聊天页并退出（willLeaveChat -> didEndChat）
    [MQManager didStartChat];
    [MQManager confirmActiveChatClient];
    [MQManager willLeaveChat];
    [MQManager didEndChat];

    // 退出后当前账号未读清零，账号 B 未读保留，水位线推进至最新服务端消息微秒时间
    XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessages].count, 0);
    XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackB].count, 1);
    NSTimeInterval watermark = [MQDataCache lastReadTimeForTrackId:trackA];
    XCTAssertEqualWithAccuracy(watermark, botUnread.createdOn.timeIntervalSince1970, 1e-6);

    // 模拟异步晚到的旧历史消息入库（created_on <= watermark），应被水位线自动置为已读
    MQMessage *lateSyncedOldMsg = [[MQMessage alloc] initWithDictionary:@{
        @"id": [NSString stringWithFormat:@"msg_old_sync_%@", [NSUUID UUID].UUIDString],
        @"track_id": trackA,
        @"enterprise_id": entId,
        @"from_type": @"agent",
        @"type": @"message",
        @"action": @"message",
        @"content": @"异步晚到的旧消息",
        @"created_on": @"2026-12-16T01:20:24.500000Z",
        @"read_status": @1
    }];
    [MQMessageDatabaseManager saveMessagesAccordingItsEnterpriseId:@[lateSyncedOldMsg]];
    XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessages].count, 0);

    // 模拟退出后仅晚 1 微秒（.856917Z > .856916Z）的新消息，严格整数微秒比较下也应保留为未读
    MQMessage *oneMicrosecondLaterMsg = [[MQMessage alloc] initWithDictionary:@{
        @"id": [NSString stringWithFormat:@"msg_1us_%@", [NSUUID UUID].UUIDString],
        @"track_id": trackA,
        @"enterprise_id": entId,
        @"from_type": @"agent",
        @"type": @"message",
        @"action": @"message",
        @"content": @"晚1微秒的新消息",
        @"created_on": @"2026-12-16T01:20:24.856917Z",
        @"read_status": @1
    }];
    [MQMessageDatabaseManager saveMessagesAccordingItsEnterpriseId:@[oneMicrosecondLaterMsg]];
    NSArray<MQMessage *> *unreadAfterFresh = [MQMessageDatabaseManager getLocalUnreadMessages];
    XCTAssertEqual(unreadAfterFresh.count, 1);
    XCTAssertEqualObjects(unreadAfterFresh.firstObject.messageId, oneMicrosecondLaterMsg.messageId);
}

- (void)testCodexReviewAccountSwitchAndExitBoundaryTimings {
    [MQNetworkIsolationMock performWithIsolatedNetwork:^{
        NSMutableArray<NSDictionary *> *capturedAckPayloads = [NSMutableArray array];
        gMockPOSTHandler = ^(NSString *urlString, id parameters, void (^success)(id), void (^failure)(NSError *)) {
            if ([parameters isKindOfClass:[NSDictionary class]] && parameters[@"msg_ids"]) {
                [capturedAckPayloads addObject:@{
                    @"url": urlString ?: @"",
                    @"params": parameters
                }];
            }
            if (success) {
                NSDictionary *paramDic = [parameters isKindOfClass:[NSDictionary class]] ? (NSDictionary *)parameters : @{};
                success(@{@"msg_ids": paramDic[@"msg_ids"] ?: @[]});
            }
        };

        NSString *appKey = [NSString stringWithFormat:@"appkey_%@", [NSUUID UUID].UUIDString];
        NSString *entId = [NSString stringWithFormat:@"98%u", 10000 + arc4random_uniform(80000)];
        NSString *trackA = [NSString stringWithFormat:@"track_A_%@", [NSUUID UUID].UUIDString];
        NSString *trackB = [NSString stringWithFormat:@"track_B'_quote_%@", [NSUUID UUID].UUIDString]; // 同时覆盖 SQL 单引号转义

        // 1) 验证账号绑定与切换清理：先绑定 custom_A -> trackA，再切换到 trackB，custom_A 绑定必须失效，防止串读
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{
            @"app_key": appKey,
            @"track_id": trackA,
            @"enterprise_id": entId
        }];
        [[MQDataCache sharedCache] bindCustomizedId:@"custom_A" toTrackId:trackA];
        XCTAssertTrue([[MQDataCache sharedCache] isCustomizedIdBoundToCurrentTrack:@"custom_A"]);
        XCTAssertEqualObjects([MQManager getCurrentCustomizedId], @"custom_A");

        [MQInit initDB];
        [MQInit initDatabaseOfEnterprise:entId];

        // 切换到 trackB（模拟 setClientOnlineWithClientId:trackB）
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{
            @"app_key": appKey,
            @"track_id": trackB,
            @"enterprise_id": entId
        }];
        XCTAssertFalse([[MQDataCache sharedCache] isCustomizedIdBoundToCurrentTrack:@"custom_A"]);
        XCTAssertEqualObjects([MQManager getCurrentCustomizedId], @"");
        XCTAssertEqualObjects([MQManager getCurrentClientId], trackB);

        // 验证回执消息 ID 类型校验：非整数字符串 ID 必须在客户端直接拦截，不向后台发起无效 HTTP 400 请求
        __block BOOL invalidAckSucceeded = YES;
        NSUInteger ackCountBeforeInvalid = capturedAckPayloads.count;
        [MQMessageAPIManager sendMessageReadStateWithConversionId:@"1001"
                                                       messageIds:@[@"msg_non_numeric_id", @0, @(-5), @YES]
                                                           action:@"msg_read"
                                                         complete:^(BOOL success, NSDictionary *result) {
            invalidAckSucceeded = success;
        }];
        XCTAssertFalse(invalidAckSucceeded);
        XCTAssertEqual(capturedAckPayloads.count, ackCountBeforeInvalid);

        // 2) 验证退出前 Socket 已接收（延迟 0.2s 入库）vs 退出转场后（控制器释放前）新到消息的相反归属
        [MQSocketManager sharedSocket].delegate = [MQMessageAPIManager sharedManager];
        [MQManager didStartChat];
        [MQManager confirmActiveChatClient];
        XCTAssertTrue([[MQDataCache sharedCache] isCurrentClientActivelyInChat]);

        // 2a) 退出前 50ms 收到一条 WebSocket 消息（JSON 中 id 为数字字符串，验证回执自动转为整数 NSNumber 且进入 0.2s 延迟写库队列）
        NSString *preExitMsgId = [NSString stringWithFormat:@"99001%u", 10000 + arc4random_uniform(80000)];
        NSDictionary *preExitPayload = @{
            @"id": preExitMsgId,
            @"action": @"message",
            @"type": @"message",
            @"from_type": @"agent",
            @"content_type": @"text",
            @"content": @"退出前看到的消息",
            @"conversation_id": @1001,
            @"track_id": trackB,
            @"enterprise_id": entId,
            @"created_on": @"2026-12-16T03:00:10.123456Z",
            @"read_status": @1
        };
        NSData *preExitData = [NSJSONSerialization dataWithJSONObject:preExitPayload options:0 error:nil];
        NSString *preExitJSON = [[NSString alloc] initWithData:preExitData encoding:NSUTF8StringEncoding];
        [[MQSocketManager sharedSocket] handleWebSocketDidReceiveMessage:preExitJSON];

        // 验证发出的所有回执 msg_ids 元素均为正整数 NSNumber（而非 NSString）
        XCTAssertGreaterThanOrEqual(capturedAckPayloads.count, 2);
        for (NSDictionary *entry in capturedAckPayloads) {
            NSArray *sentIds = entry[@"params"][@"msg_ids"];
            XCTAssertGreaterThan(sentIds.count, 0);
            for (id sentId in sentIds) {
                XCTAssertTrue([sentId isKindOfClass:[NSNumber class]]);
                XCTAssertGreaterThan([(NSNumber *)sentId longLongValue], 0);
            }
        }

        // 2b) 50ms 后（在 0.2s 延迟写库触发前）用户点击返回触发退出转场 willLeaveChat
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
        [MQManager willLeaveChat];
        XCTAssertFalse([[MQDataCache sharedCache] isCurrentClientActivelyInChat]);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessages].count, 0);

        // 2c) 转场动画尚未结束（dealloc / didEndChat 尚未执行），下层页面已出现时（+50ms）客服新发来一条消息
        NSString *postExitMsgId = [NSString stringWithFormat:@"99002%u", 10000 + arc4random_uniform(80000)];
        NSDictionary *postExitPayload = @{
            @"id": postExitMsgId,
            @"action": @"message",
            @"type": @"message",
            @"from_type": @"agent",
            @"content_type": @"text",
            @"content": @"退出转场期间新到的未读消息",
            @"conversation_id": @1001,
            @"track_id": trackB,
            @"enterprise_id": entId,
            @"created_on": @"2026-12-16T03:00:10.500000Z",
            @"read_status": @1
        };
        NSData *postExitData = [NSJSONSerialization dataWithJSONObject:postExitPayload options:0 error:nil];
        NSString *postExitJSON = [[NSString alloc] initWithData:postExitData encoding:NSUTF8StringEncoding];
        [[MQSocketManager sharedSocket] handleWebSocketDidReceiveMessage:postExitJSON];

        // 等待两条消息的 0.2s 延迟写库全部完成，再执行控制器释放 didEndChat
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.35]];
        [MQManager didEndChat];

        // 验证：退出前到达的消息不回流为未读，退出后转场期间到达的新消息不被 didEndChat 误清，精确只剩 postExitMsgId 1 条未读！
        NSArray<MQMessage *> *finalUnread = [MQMessageDatabaseManager getLocalUnreadMessages];
        XCTAssertEqual(finalUnread.count, 1);
        XCTAssertEqualObjects(finalUnread.firstObject.messageId, postExitMsgId);

        // 3) 验证交互式侧滑返回取消（willLeaveChat -> cancelLeaveChat）恢复会话并清理期间消息
        [MQManager didStartChat];
        [MQManager confirmActiveChatClient];
        [MQManager willLeaveChat];
        XCTAssertFalse([[MQDataCache sharedCache] isCurrentClientActivelyInChat]);
        [MQManager cancelLeaveChat];
        XCTAssertTrue([[MQDataCache sharedCache] isCurrentClientActivelyInChat]);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessages].count, 0);
        [MQManager willLeaveChat];
        [MQManager didEndChat];

        // 4) 验证异常时间触发设备本地兜底时，入库时与退出会话后（willLeaveChat + didEndChat）均不会把设备时钟推进到已读水位线
        NSTimeInterval watermarkBeforeCorrupt = [MQDataCache lastReadTimeForTrackId:trackB];
        [MQManager didStartChat];
        [MQManager confirmActiveChatClient];
        MQMessage *corruptTimeMsg = [[MQMessage alloc] initWithDictionary:@{
            @"id": [NSString stringWithFormat:@"msg_corrupt_%@", [NSUUID UUID].UUIDString],
            @"track_id": trackB,
            @"enterprise_id": entId,
            @"from_type": @"agent",
            @"type": @"message",
            @"action": @"message",
            @"content": @"损坏时间消息",
            @"created_on": @"bad-timestamp",
            @"read_status": @1
        }];
        XCTAssertTrue(corruptTimeMsg.hasFallbackTimestamp);
        [MQMessageDatabaseManager saveMessagesAccordingItsEnterpriseId:@[corruptTimeMsg]];
        XCTAssertEqualWithAccuracy([MQDataCache lastReadTimeForTrackId:trackB], watermarkBeforeCorrupt, 1e-6);
        [MQManager willLeaveChat];
        [MQManager didEndChat];
        // 退出后再断言一次：数据库排除 _mq_fallback_ts 行后，水位线依然保持原值不被兜底本地时间污染
        XCTAssertEqualWithAccuracy([MQDataCache lastReadTimeForTrackId:trackB], watermarkBeforeCorrupt, 1e-6);
    }];
}

- (void)testCodexRound2PendingSwitchExitAndEmptyDBPolling {
    [MQNetworkIsolationMock performWithIsolatedNetwork:^{
        [[MQSocketManager sharedSocket] closeSocket];
        XCTAssertFalse([MQSocketManager sharedSocket].isSocketOpen);

        NSString *appKey = [NSString stringWithFormat:@"appkey_r2_%@", [NSUUID UUID].UUIDString];
        NSString *entId = [NSString stringWithFormat:@"97%u", 10000 + arc4random_uniform(80000)];

        MQMessage *(^makeUnreadMsg)(NSString *, NSString *, NSString *) = ^MQMessage *(NSString *trackId, NSString *msgId, NSString *isoTime) {
            return [[MQMessage alloc] initWithDictionary:@{
                @"id": msgId,
                @"track_id": trackId,
                @"enterprise_id": entId,
                @"from_type": @"agent",
                @"type": @"message",
                @"action": @"message",
                @"content": @"待读客服消息",
                @"created_on": isoTime,
                @"read_status": @1
            }];
        };

        // =========================================================================
        // 场景 1A：访客 A、B 各有 1 条未读，当前是 A，设置自定义账号 B 后立即返回；
        //         绑定回调在【退出动画转场中】（viewWillDisappear 后、dealloc 前）完成 -> A 与 B 未读都必须保留
        // =========================================================================
        NSString *trackA1 = [NSString stringWithFormat:@"track_A1_%@", [NSUUID UUID].UUIDString];
        NSString *trackB1 = [NSString stringWithFormat:@"track_B1_%@", [NSUUID UUID].UUIDString];
        NSString *customA1 = [NSString stringWithFormat:@"custA1_%u", 100000 + arc4random_uniform(800000)];
        NSString *customB1 = [NSString stringWithFormat:@"custB1_%u", 100000 + arc4random_uniform(800000)];

        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackA1, @"enterprise_id": entId}];
        [MQInit initDB];
        [MQInit initDatabaseOfEnterprise:entId];
        [[MQDataCache sharedCache] bindCustomizedId:customA1 toTrackId:trackA1];
        [MQMessageDatabaseManager saveMessagesAccordingItsEnterpriseId:@[
            makeUnreadMsg(trackA1, @"8100001", @"2026-12-16T04:00:01.100000Z"),
            makeUnreadMsg(trackB1, @"8100002", @"2026-12-16T04:00:02.200000Z")
        ]];
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackA1].count, 1);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackB1].count, 1);

        __weak MQChatViewController *weakVC1 = nil;
        @autoreleasepool {
            [MQChatViewConfig sharedConfig].customizedId = customB1;
            MQTestExitingChatViewController *vc = [[MQTestExitingChatViewController alloc] initWithChatViewManager:[MQChatViewConfig sharedConfig]];
            weakVC1 = vc;
            [vc loadViewIfNeeded];
            [vc beginAppearanceTransition:YES animated:NO];
            [vc endAppearanceTransition];
            XCTAssertTrue([MQDataCache sharedCache].isShowConversation);

            // 开始返回：此时 customB1 尚未完成绑定，应关闭自动已读并跳过清未读
            vc.simulateLeavingHierarchy = YES;
            [vc beginAppearanceTransition:NO animated:YES];
            XCTAssertFalse([MQDataCache sharedCache].isShowConversation);
            XCTAssertTrue([MQDataCache sharedCache].didHandleChatExit);

            // 退出动画期间：绑定 B 成功并触发上线确认
            [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackB1, @"enterprise_id": entId}];
            [[MQDataCache sharedCache] bindCustomizedId:customB1 toTrackId:trackB1];
            [MQManager confirmActiveChatClient];
            XCTAssertFalse([[MQDataCache sharedCache] isCurrentClientActivelyInChat]);

            // 结束转场释放控制器（触发 dealloc -> completeChat -> didEndChat）
            [vc endAppearanceTransition];
            vc = nil;
        }
        XCTAssertNil(weakVC1);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackA1].count, 1);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackB1].count, 1);

        // =========================================================================
        // 场景 1B：绑定回调在【控制器释放（dealloc / didEndChat）之后】才完成 -> A 与 B 未读也都必须保留
        // =========================================================================
        NSString *trackA2 = [NSString stringWithFormat:@"track_A2_%@", [NSUUID UUID].UUIDString];
        NSString *trackB2 = [NSString stringWithFormat:@"track_B2_%@", [NSUUID UUID].UUIDString];
        NSString *customA2 = [NSString stringWithFormat:@"custA2_%u", 100000 + arc4random_uniform(800000)];
        NSString *customB2 = [NSString stringWithFormat:@"custB2_%u", 100000 + arc4random_uniform(800000)];

        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackA2, @"enterprise_id": entId}];
        [[MQDataCache sharedCache] bindCustomizedId:customA2 toTrackId:trackA2];
        [MQMessageDatabaseManager saveMessagesAccordingItsEnterpriseId:@[
            makeUnreadMsg(trackA2, @"8200001", @"2026-12-16T04:10:01.100000Z"),
            makeUnreadMsg(trackB2, @"8200002", @"2026-12-16T04:10:02.200000Z")
        ]];

        __weak MQChatViewController *weakVC2 = nil;
        @autoreleasepool {
            [MQChatViewConfig sharedConfig].customizedId = customB2;
            MQTestExitingChatViewController *vc = [[MQTestExitingChatViewController alloc] initWithChatViewManager:[MQChatViewConfig sharedConfig]];
            weakVC2 = vc;
            [vc loadViewIfNeeded];
            [vc beginAppearanceTransition:YES animated:NO];
            [vc endAppearanceTransition];
            vc.simulateLeavingHierarchy = YES;
            [vc beginAppearanceTransition:NO animated:YES];
            [vc endAppearanceTransition];
            vc = nil; // 先释放控制器并完成 didEndChat
        }
        XCTAssertNil(weakVC2);

        // 控制器释放后，异步绑定 B 才返回并调用 confirmActiveChatClient
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackB2, @"enterprise_id": entId}];
        [[MQDataCache sharedCache] bindCustomizedId:customB2 toTrackId:trackB2];
        [MQManager confirmActiveChatClient];
        XCTAssertFalse([[MQDataCache sharedCache] isCurrentClientActivelyInChat]);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackA2].count, 1);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackB2].count, 1);

        // =========================================================================
        // 场景 1C：切换 B 时开始侧滑退出 -> 侧滑途中 B 绑定完成 -> 用户【取消侧滑】并实际看到 B 的消息，再正常退出
        //         -> A 保持 1 条未读，B 应被正常标记为已读（0 条未读）
        // =========================================================================
        NSString *trackA3 = [NSString stringWithFormat:@"track_A3_%@", [NSUUID UUID].UUIDString];
        NSString *trackB3 = [NSString stringWithFormat:@"track_B3_%@", [NSUUID UUID].UUIDString];
        NSString *customA3 = [NSString stringWithFormat:@"custA3_%u", 100000 + arc4random_uniform(800000)];
        NSString *customB3 = [NSString stringWithFormat:@"custB3_%u", 100000 + arc4random_uniform(800000)];

        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackA3, @"enterprise_id": entId}];
        [[MQDataCache sharedCache] bindCustomizedId:customA3 toTrackId:trackA3];
        [MQMessageDatabaseManager saveMessagesAccordingItsEnterpriseId:@[
            makeUnreadMsg(trackA3, @"8300001", @"2026-12-16T04:20:01.100000Z"),
            makeUnreadMsg(trackB3, @"8300002", @"2026-12-16T04:20:02.200000Z")
        ]];

        @autoreleasepool {
            [MQChatViewConfig sharedConfig].customizedId = customB3;
            MQTestExitingChatViewController *vc = [[MQTestExitingChatViewController alloc] initWithChatViewManager:[MQChatViewConfig sharedConfig]];
            [vc loadViewIfNeeded];
            [vc beginAppearanceTransition:YES animated:NO];
            [vc endAppearanceTransition];

            // 开始侧滑返回（此时 B 尚未完成绑定）
            vc.simulateLeavingHierarchy = YES;
            [vc beginAppearanceTransition:NO animated:YES];
            XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackB3].count, 1);

            // 侧滑途中 B 完成绑定与上线确认（此时仍处于退出态，B 仍保持 1 条未读）
            [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackB3, @"enterprise_id": entId}];
            [[MQDataCache sharedCache] bindCustomizedId:customB3 toTrackId:trackB3];
            [MQManager confirmActiveChatClient];
            XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackB3].count, 1);

            // 用户取消侧滑返回，重新回到聊天页看到 B 的消息
            vc.simulateLeavingHierarchy = NO;
            [vc beginAppearanceTransition:YES animated:YES];
            [vc endAppearanceTransition];
            XCTAssertTrue([[MQDataCache sharedCache] isCurrentClientActivelyInChat]);
            XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackB3].count, 0);
            XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackA3].count, 1);

            // 随后正常退出聊天页
            vc.simulateLeavingHierarchy = YES;
            [vc beginAppearanceTransition:NO animated:YES];
            [vc endAppearanceTransition];
            vc = nil;
        }
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackA3].count, 1);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:trackB3].count, 0);

        // =========================================================================
        // 场景 2：Socket 断开下的空库轮询（覆盖 getUnreadMessagesWithCompletion: 与 getUnreadMessagesWithCustomizedId:completion:）
        //        先查空库 -> 服务端新增 1 条客服消息 -> 连续查询两次都返回该同一条未读，且不推进 lastReadTime -> 进聊天页退出后再查为 0 条
        // =========================================================================
        NSString *trackPoll = [NSString stringWithFormat:@"track_poll_%@", [NSUUID UUID].UUIDString];
        NSString *customPoll = [NSString stringWithFormat:@"custPoll_%u", 100000 + arc4random_uniform(800000)];
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackPoll, @"enterprise_id": entId}];
        [[MQDataCache sharedCache] bindCustomizedId:customPoll toTrackId:trackPoll];

        NSMutableArray<MQMessage *> *serverInbox = [NSMutableArray array];
        NSMutableArray<NSString *> *recordedQueryOrigins = [NSMutableArray array];

        gMockMQPostHandler = ^(NSString *urlString, id parameters, void (^success)(id), void (^failure)(NSError *)) {
            NSDictionary *params = [parameters isKindOfClass:[NSDictionary class]] ? (NSDictionary *)parameters : @{};
            if ([params[@"dev_client_id"] isEqualToString:customPoll]) {
                if (success) {
                    success(@{@"track_id": trackPoll});
                }
                return;
            }
            if (success) {
                success(@{});
            }
        };

        gMockServerMessagesHandler = ^(NSString *reqTrackId, NSString *msgCreatedOn, void (^success)(NSInteger, NSArray<MQMessage *> *), void (^failure)(NSError *)) {
            [recordedQueryOrigins addObject:msgCreatedOn ?: @""];
            NSDate *originDate = [MQDateUtil tryParseUTCDateString:msgCreatedOn];
            int64_t originMicros = originDate ? [MQDataCache microsecondsFromTimestamp:originDate.timeIntervalSince1970] : 0;
            NSMutableArray<MQMessage *> *matched = [NSMutableArray array];
            for (MQMessage *serverMsg in serverInbox) {
                if ([serverMsg.trackId isEqualToString:reqTrackId] &&
                    [MQDataCache microsecondsFromTimestamp:serverMsg.createdOn.timeIntervalSince1970] > originMicros) {
                    [matched addObject:[serverMsg copy]];
                }
            }
            if (success) {
                success(matched.count, matched);
            }
        };

        // 2.1) 首次空库查询：返回 0 条，记录固定首次起点，且不推进已读水位线
        __block NSArray *poll1Result = nil;
        [MQManager getUnreadMessagesWithCompletion:^(NSArray *messages, NSError *error) {
            XCTAssertNil(error);
            poll1Result = messages;
        }];
        XCTAssertEqual(poll1Result.count, 0);
        XCTAssertEqual([MQDataCache lastReadTimeForTrackId:trackPoll], 0);
        NSTimeInterval fixedInitialOrigin = [MQDataCache initialUnreadQueryTimeForTrackId:trackPoll];
        XCTAssertGreaterThan(fixedInitialOrigin, 0);

        // 2.2) 间隔 50ms 后模拟客服发来 1 条新消息（Socket 断开未入本地库），再等待 50ms 让当前设备时间晚于该消息时间
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
        NSString *newAgentIsoTime = [MQDateUtil iso8601StringFromUTCDate:[NSDate date]];
        MQMessage *newServerUnread = makeUnreadMsg(trackPoll, @"8400001", newAgentIsoTime);
        [serverInbox addObject:newServerUnread];
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];

        // 2.3) 第二次查询（getUnreadMessagesWithCompletion:）：应复用首次查询起点，成功取回该条新未读，且不推进 lastReadTime
        __block NSArray<MQMessage *> *poll2Result = nil;
        [MQManager getUnreadMessagesWithCompletion:^(NSArray *messages, NSError *error) {
            XCTAssertNil(error);
            poll2Result = messages;
        }];
        XCTAssertEqual(recordedQueryOrigins.count, 2);
        XCTAssertEqualObjects(recordedQueryOrigins[0], recordedQueryOrigins[1]);
        XCTAssertEqual(poll2Result.count, 1);
        XCTAssertEqualObjects(poll2Result.firstObject.messageId, @"8400001");
        XCTAssertEqual([MQDataCache lastReadTimeForTrackId:trackPoll], 0);

        // 2.4) 第三次连续查询（通过 getUnreadMessagesWithCustomizedId:completion:）：同样应返回同一条未读，不重复亦不丢失
        __block NSArray<MQMessage *> *poll3Result = nil;
        [MQManager getUnreadMessagesWithCustomizedId:customPoll completion:^(NSArray *messages, NSError *error) {
            XCTAssertNil(error);
            poll3Result = messages;
        }];
        XCTAssertEqual(poll3Result.count, 1);
        XCTAssertEqualObjects(poll3Result.firstObject.messageId, @"8400001");
        XCTAssertEqual([MQDataCache lastReadTimeForTrackId:trackPoll], 0);

        // 2.5) 打开聊天页看到消息并退出后，两个接口再次查询均应为 0 条
        [MQManager didStartChat];
        [MQManager confirmActiveChatClient];
        [MQManager willLeaveChat];
        [MQManager didEndChat];
        XCTAssertGreaterThan([MQDataCache lastReadTimeForTrackId:trackPoll], 0);

        __block NSArray *poll4Result = nil;
        [MQManager getUnreadMessagesWithCompletion:^(NSArray *messages, NSError *error) {
            XCTAssertNil(error);
            poll4Result = messages;
        }];
        XCTAssertEqual(poll4Result.count, 0);

        __block NSArray *poll5Result = nil;
        [MQManager getUnreadMessagesWithCustomizedId:customPoll completion:^(NSArray *messages, NSError *error) {
            XCTAssertNil(error);
            poll5Result = messages;
        }];
        XCTAssertEqual(poll5Result.count, 0);
    }];
}

- (void)testCodexRound3AckRecursionGuardAndCrossVisitorRetryIsolation {
    [MQNetworkIsolationMock performWithIsolatedNetwork:^{
        MQReadStateCacheManager *ackMgr = [MQReadStateCacheManager defaultManager];
        [[ackMgr valueForKey:@"cacheAckList"] removeAllObjects];
        [[ackMgr valueForKey:@"cacheDeliveredAckList"] removeAllObjects];

        NSString *appKey = [NSString stringWithFormat:@"appkey_r3_%@", [NSUUID UUID].UUIDString];
        NSString *entIdA = [NSString stringWithFormat:@"96%u", 10000 + arc4random_uniform(80000)];
        NSString *entIdB = [NSString stringWithFormat:@"95%u", 10000 + arc4random_uniform(80000)];
        NSString *trackA = [NSString stringWithFormat:@"track_r3_A_%@", [NSUUID UUID].UUIDString];
        NSString *trackB = [NSString stringWithFormat:@"track_r3_B_%@", [NSUUID UUID].UUIDString];

        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackA, @"enterprise_id": entIdA}];
        [MQInit initDB];
        [MQInit initDatabaseOfEnterprise:entIdA];

        NSMutableArray<NSDictionary *> *sentAckRequests = [NSMutableArray array];
        __block NSInteger currentPostDepth = 0;
        __block NSInteger maxObservedPostDepth = 0;
        __block BOOL shouldFailNetwork = YES;

        gMockPOSTHandler = ^(NSString *urlString, id parameters, void (^success)(id), void (^failure)(NSError *)) {
            currentPostDepth++;
            if (currentPostDepth > maxObservedPostDepth) {
                maxObservedPostDepth = currentPostDepth;
            }
            @try {
                if ([parameters isKindOfClass:[NSDictionary class]] && parameters[@"msg_ids"]) {
                    [sentAckRequests addObject:[(NSDictionary *)parameters copy]];
                }
                if (shouldFailNetwork) {
                    if (failure) {
                        failure([NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorTimedOut userInfo:nil]);
                    }
                } else {
                    NSDictionary *paramDic = [parameters isKindOfClass:[NSDictionary class]] ? (NSDictionary *)parameters : @{};
                    if (success) {
                        success(@{@"msg_ids": paramDic[@"msg_ids"] ?: @[]});
                    }
                }
            } @finally {
                currentPostDepth--;
            }
        };

        // =========================================================================
        // 1) 入队前参数校验：conv_id == 0、空/负会话 ID、非法 msg_ids、非法 action、空企业/访客均直接丢弃，不入队亦不发请求
        // =========================================================================
        [ackMgr sendMessageReadStateAckData:@{@"action": @"msg_read", @"conv_id": @0, @"msg_ids": @[@101]}];
        [ackMgr sendMessageReadStateAckData:@{@"action": @"msg_read", @"conv_id": @"", @"msg_ids": @[@101]}];
        [ackMgr sendMessageReadStateAckData:@{@"action": @"msg_read", @"conv_id": @(-9), @"msg_ids": @[@101]}];
        [ackMgr sendMessageReadStateAckData:@{@"action": @"msg_read", @"conv_id": @3001, @"msg_ids": @[@"non_int"]}];
        [ackMgr sendMessageReadStateAckData:@{@"action": @"unknown_act", @"conv_id": @3001, @"msg_ids": @[@101]}];
        XCTAssertEqual([[ackMgr valueForKey:@"cacheAckList"] count], 0);
        XCTAssertEqual([[ackMgr valueForKey:@"cacheDeliveredAckList"] count], 0);
        XCTAssertEqual(sentAckRequests.count, 0);

        // =========================================================================
        // 2) 同步失败 + 超过 2s 退避阈值（设为 3s 前）触发重试：绝不产生递归嵌套，且异常脏记录自动剔除
        // =========================================================================
        shouldFailNetwork = YES;
        [ackMgr sendMessageReadStateAckData:@{@"action": @"msg_read", @"conv_id": @3001, @"msg_ids": @[@102]}];
        NSMutableArray *cacheList = [ackMgr valueForKey:@"cacheAckList"];
        XCTAssertEqual(cacheList.count, 1);
        XCTAssertEqual(sentAckRequests.count, 1);
        XCTAssertEqualObjects(sentAckRequests.lastObject[@"track_id"], trackA);
        XCTAssertEqualObjects(sentAckRequests.lastObject[@"msg_ids"], @[@102]);

        // 将消息 102 的缓存时间调到 3 秒前（满足 >= 2s 重试条件），并额外构造一条脏 conv_id=0 记录直接塞入缓存验证防御纵深
        id cachedModel102 = cacheList.firstObject;
        [cachedModel102 setValue:[NSDate dateWithTimeIntervalSinceNow:-3.0] forKey:@"sendDate"];
        Class cacheModelCls = [cachedModel102 class];
        id injectedBadModel = [cacheModelCls new];
        [injectedBadModel setValue:[NSDate dateWithTimeIntervalSinceNow:-3.0] forKey:@"sendDate"];
        [injectedBadModel setValue:@0 forKey:@"reSendCount"];
        [injectedBadModel setValue:@{@"action": @"msg_read", @"conv_id": @0, @"msg_ids": @[@999]} forKey:@"resourceData"];
        [cacheList insertObject:injectedBadModel atIndex:0];

        maxObservedPostDepth = 0;
        NSUInteger requestsBeforeRetryTrigger = sentAckRequests.count;
        // 触发另一次同步网络失败（消息 103），驱使 trySendCacheAck 重试
        [ackMgr sendMessageReadStateAckData:@{@"action": @"msg_read", @"conv_id": @3001, @"msg_ids": @[@103]}];
        // 验证：103 的同步失败最多触发一轮非重入重试（103 首次 + 102 单次重试，深度 <= 2，绝无无限递归），脏 conv_id=0 被剔除且未发送
        XCTAssertLessThanOrEqual(maxObservedPostDepth, 2);
        XCTAssertEqual(sentAckRequests.count - requestsBeforeRetryTrigger, 2); // 仅 103 首次发送 + 102 重试一次，脏 999 为 0 次
        NSMutableArray *afterRetryCache = [ackMgr valueForKey:@"cacheAckList"];
        XCTAssertEqual(afterRetryCache.count, 2); // 仅保留 102 与 103，脏 conv_id=0 已剔除
        XCTAssertEqual([[cachedModel102 valueForKey:@"reSendCount"] intValue], 1);

        // =========================================================================
        // 3) 跨访客 / 跨企业重试隔离：切换到访客 B 后触发重试，B 的任何请求中绝不包含 A 的消息 102 / 103
        // =========================================================================
        // 将 A 的两条待重试回执时间均调至 10 秒前（满足第二次 >= 4s 重试阈值）
        for (id model in afterRetryCache) {
            [model setValue:[NSDate dateWithTimeIntervalSinceNow:-10.0] forKey:@"sendDate"];
        }
        [sentAckRequests removeAllObjects];

        // 切换到同一企业下的访客 B
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackB, @"enterprise_id": entIdA}];
        // B 发送消息 205 且同步失败触发 trySendCacheAck
        [ackMgr sendMessageReadStateAckData:@{@"action": @"msg_read", @"conv_id": @4002, @"msg_ids": @[@205]}];
        XCTAssertEqual(sentAckRequests.count, 1);
        for (NSDictionary *req in sentAckRequests) {
            XCTAssertEqualObjects(req[@"track_id"], trackB);
            XCTAssertEqualObjects(req[@"msg_ids"], @[@205]);
            XCTAssertFalse([req[@"msg_ids"] containsObject:@102]);
            XCTAssertFalse([req[@"msg_ids"] containsObject:@103]);
        }

        // 切换到另一企业 entIdB（即便 trackId 与 A 相同，企业不同也必须跳过）
        [sentAckRequests removeAllObjects];
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackA, @"enterprise_id": entIdB}];
        [ackMgr trySendCacheAck];
        XCTAssertEqual(sentAckRequests.count, 0);

        // 切回原企业 + 原访客 A，网络恢复后触发重试：A 的 102 与 103 应以 A 自己的身份成功重试并清空出队
        shouldFailNetwork = NO;
        [sentAckRequests removeAllObjects];
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": appKey, @"track_id": trackA, @"enterprise_id": entIdA}];
        [ackMgr trySendCacheAck];
        XCTAssertEqual(sentAckRequests.count, 2);
        for (NSDictionary *req in sentAckRequests) {
            XCTAssertEqualObjects(req[@"track_id"], trackA);
            XCTAssertEqualObjects(req[@"ent_Id"], @(entIdA.longLongValue));
            XCTAssertFalse([req[@"msg_ids"] containsObject:@205]);
        }
        // A 的两条已成功移除，仅剩 B 的 205 留在缓存中等待 B 身份
        NSMutableArray *remainingAfterASuccess = [ackMgr valueForKey:@"cacheAckList"];
        XCTAssertEqual(remainingAfterASuccess.count, 1);
        NSDictionary *remainingData = [remainingAfterASuccess.firstObject valueForKey:@"resourceData"];
        XCTAssertEqualObjects(remainingData[@"track_id"], trackB);
        XCTAssertEqualObjects(remainingData[@"msg_ids"], @[@205]);

        [remainingAfterASuccess removeAllObjects];
    }];
}

- (void)testLateScheduleDoesNotReadPreviousVisitorMessages {
    [MQNetworkIsolationMock performWithIsolatedNetwork:^{
        NSString *appKey = NSUUID.UUID.UUIDString;
        NSString *entId = [NSString stringWithFormat:@"87%u", 10000 + arc4random_uniform(80000)];
        NSString *visitorA = NSUUID.UUID.UUIDString;
        NSString *visitorB = NSUUID.UUID.UUIDString;
        void (^activate)(NSString *) = ^(NSString *trackId) {
            [MQDataCache switchAndSaveMQDataCacheWitchDic:@{
                @"app_key": appKey, @"enterprise_id": entId, @"track_id": trackId, @"visit_id": @"100"
            }];
        };
        [MQInit initDB];
        activate(visitorA);
        [MQInit initDatabaseOfEnterprise:entId];
        NSDictionary *message = @{
            @"id": @71001, @"conversation_id": @9123, @"track_id": visitorA, @"enterprise_id": entId,
            @"action": @"message", @"type": @"message", @"from_type": @"agent", @"read_status": @1,
            @"content": @"hello", @"created_on": @"2026-12-16T08:00:00.100000Z"
        };
        [MQMessageDatabaseManager saveMessagesAccordingItsEnterpriseId:@[[[MQMessage alloc] initWithDictionary:message]]];
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:visitorA].count, 1);

        __block void (^respond)(id) = nil;
        __block NSUInteger ackCount = 0;
        gMockMQPostHandler = ^(NSString *url, id params, void (^success)(id), void (^failure)(NSError *)) {
            XCTAssertEqualObjects(params[@"track_id"], visitorA);
            respond = [success copy];
        };
        gMockPOSTHandler = ^(NSString *url, id params, void (^success)(id), void (^failure)(NSError *)) {
            if (params[@"msg_ids"]) {
                ackCount++;
            }
        };
        __block NSUInteger callbacks = 0;
        [MQConversationAPIManager scheduledConversationWithAction:^(id conv, id agent, id client, NSArray *messages, NSError *error) {
            callbacks++;
            XCTAssertEqualObjects(error.domain, NSURLErrorDomain);
            XCTAssertEqual(error.code, NSURLErrorCancelled);
            XCTAssertNil(conv);
            XCTAssertNil(messages);
        }];
        XCTAssertNotNil(respond);
        if (!respond) return;

        // A 的分配尚未完成。同一访客重复上线仍被拦截，切到 B 则必须发出绑定请求。
        XCTAssertEqual([MQManager getCurrentState], MQStateAllocatingAgent);
        MQChatViewService *service = [[MQChatViewService alloc] initWithDelegate:nil errorDelegate:nil];
        MQChatViewConfig *config = [MQChatViewConfig sharedConfig];
        [config setConfigToDefault];
        __block NSUInteger bindings = 0;
        gMockMQPostHandler = ^(NSString *url, id params, void (^success)(id), void (^failure)(NSError *)) {
            XCTAssertEqualObjects(params[@"dev_client_id"], @"custom_visitor_B");
            bindings++;
        };
        [service setClientOnline];
        XCTAssertEqual(bindings, 0);
        config.customizedId = @"custom_visitor_B";
        [service setClientOnline];
        XCTAssertEqual(bindings, 1);
        [config setConfigToDefault];

        activate(visitorB);
        XCTAssertEqual([MQManager getCurrentState], MQStateInitialized);
        [MQDataCache sharedCache].isShowConversation = YES;
        [MQManager confirmActiveChatClient];
        respond(@{@"result": @"success", @"success": @YES, @"conv": @{@"id": @9123, @"track_id": visitorA},
                  @"agent": @{@"id": @103, @"nickname": @"agent"}, @"messages": @[message]});
        XCTAssertEqual(callbacks, 1);
        XCTAssertEqual(ackCount, 0);
        XCTAssertEqual([MQManager getCurrentState], MQStateInitialized);
        XCTAssertEqualObjects([MQDataCache sharedCache].trackId, visitorB);
        XCTAssertTrue([[MQDataCache sharedCache] isCurrentClientActivelyInChat]);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:visitorA].count, 1);
        [MQManager didEndChat];
    }];
}

- (void)testStaleVisitRefreshCannotRestorePreviousClient {
    [MQNetworkIsolationMock performWithIsolatedNetwork:^{
        NSString *key = NSUUID.UUID.UUIDString;
        NSDictionary *visitorA = @{@"app_key": key, @"track_id": @"a", @"enterprise_id": @"957711", @"visit_id": @"101"};
        [MQDataCache switchAndSaveMQDataCacheWitchDic:visitorA];
        __block void (^refresh)(id) = nil;
        __block NSUInteger callbacks = 0;
        gMockPOSTHandler = ^(NSString *url, id params, void (^success)(id), void (^failure)(NSError *)) {
            XCTAssertEqualObjects(params[@"track_id"], @"a");
            refresh = [success copy];
        };
        gMockMQPostHandler = ^(NSString *url, id params, void (^success)(id), void (^failure)(NSError *)) {
            XCTFail(@"过期的访问 ID 刷新不应再触发分配");
        };
        [MQConversationAPIManager getScheduledConversationWithAction:^(id conv, id agent, id client, NSArray *messages, NSError *error) {
            callbacks++;
            XCTAssertEqualObjects(error.domain, NSURLErrorDomain);
            XCTAssertEqual(error.code, NSURLErrorCancelled);
        }];
        XCTAssertNotNil(refresh);
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": key, @"track_id": @"b", @"enterprise_id": @"957711", @"visit_id": @"102"}];
        if (refresh) refresh(visitorA);
        XCTAssertEqual(callbacks, 1);
        XCTAssertEqualObjects([MQManager getCurrentClientId], @"b");
    }];
}

- (void)testStaleHistoryIsCancelledBeforeDatabaseUpdate {
    [MQNetworkIsolationMock performWithIsolatedNetwork:^{
        NSString *key = NSUUID.UUID.UUIDString;
        NSString *entId = [NSString stringWithFormat:@"86%u", 10000 + arc4random_uniform(80000)];
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": key, @"track_id": @"a", @"enterprise_id": entId}];
        [MQInit initDatabaseOfEnterprise:entId];
        __block void (^reply)(NSInteger, NSArray *) = nil;
        gMockServerMessagesHandler = ^(NSString *track, NSString *since, void (^success)(NSInteger, NSArray *), void (^failure)(NSError *)) {
            XCTAssertEqualObjects(track, @"a");
            reply = [success copy];
        };
        __block NSUInteger cancelled = 0;
        [MQManager getServerHistoryMessagesWithUTCMsgDate:NSDate.date messagesNumber:10 success:^(NSArray *messages) {
            XCTFail(@"切换访客后不应继续返回旧会话历史");
        } failure:^(NSError *error) {
            XCTAssertEqual(error.code, NSURLErrorCancelled);
            cancelled++;
        }];
        XCTAssertNotNil(reply);
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{@"app_key": key, @"track_id": @"b", @"enterprise_id": entId}];
        MQMessage *message = [[MQMessage alloc] initWithDictionary:@{
            @"id": @71002, @"track_id": @"a", @"enterprise_id": entId, @"from_type": @"agent",
            @"type": @"message", @"action": @"message", @"content": @"hello", @"read_status": @1,
            @"created_on": @"2026-12-16T08:00:00.100000Z"
        }];
        if (reply) reply(1, @[message]);
        XCTAssertEqual(cancelled, 1);
        XCTAssertEqual([MQMessageDatabaseManager getLocalUnreadMessagesWithTrackId:@"a"].count, 0);
    }];
}

- (void)testMissingVisitIdFailsBeforeAllocation {
    [MQNetworkIsolationMock performWithIsolatedNetwork:^{
        [MQDataCache switchAndSaveMQDataCacheWitchDic:@{
            @"app_key": NSUUID.UUID.UUIDString, @"track_id": @"visitor", @"enterprise_id": @"957712"
        }];
        gMockMQPostHandler = ^(NSString *url, id params, void (^success)(id), void (^failure)(NSError *)) {
            XCTFail(@"缺少访问 ID 时不应发送分配请求");
        };
        __block NSUInteger callbacks = 0;
        [MQConversationAPIManager scheduledConversationWithAction:^(id conv, id agent, id client, NSArray *messages, NSError *error) {
            callbacks++;
            XCTAssertEqual(error.code, MQErrorCodeParameterError);
        }];
        XCTAssertEqual(callbacks, 1);
        XCTAssertNotEqual([MQManager getCurrentState], MQStateAllocatingAgent);
    }];
}

- (void)testReleasingUnpresentedChatControllerPreservesActiveChat {
    MQDataCache *cache = [MQDataCache sharedCache];
    BOOL wasVisible = cache.isShowConversation;
    BOOL wasConfirmed = cache.hasConfirmedChatClient;
    cache.isShowConversation = YES;
    cache.hasConfirmedChatClient = YES;
    __weak MQChatViewController *releasedController;
    @autoreleasepool {
        MQChatViewManager *manager = [MQChatViewManager new];
        MQChatViewController *controller = [manager createMQChatViewController];
        XCTAssertNotNil(controller);
        XCTAssertFalse(controller.isViewLoaded);
        releasedController = controller;
    }
    XCTAssertNil(releasedController);
    XCTAssertTrue(cache.isShowConversation);
    XCTAssertTrue(cache.hasConfirmedChatClient);
    cache.isShowConversation = wasVisible;
    cache.hasConfirmedChatClient = wasConfirmed;
}

@end
