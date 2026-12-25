//
//  MQChatViewController.m
//  MeiQiaSDK
//
//  Created by ijinmao on 15/10/28.
//  Copyright © 2015年 MeiQia Inc. All rights reserved.
//

#import <AVFoundation/AVFoundation.h>
#import "MQWindowUtil.h"
#import "MQChatViewController.h"
#import "MQChatViewTableDataSource.h"
#import "MQChatViewService.h"
#import "MQCellModelProtocol.h"
#import "MQChatDeviceUtil.h"
#import "MQBottomBar.h"
#import "MQTabInputContentView.h"
#import "MQKeyboardController.h"
#import "MQToast.h"
#import "MQRecordView.h"
#import "MQBundleUtil.h"
#import "MQImageUtil.h"
#import <MeiQiaSDK/MQDefinition.h>
#import "MQEvaluationView.h"
#import "MQAssetUtil.h"
#import "MQStringSizeUtil.h"
#import "MQTransitioningAnimation.h"
#import "UIView+MQLayout.h"
#import "MQCustomizedUIText.h"
#import "MQImageUtil.h"
#import "MQRecorderView.h"
#import "MQMessageFormViewManager.h"
#import "MQPreChatFormListViewController.h"
#import "MQRefresh.h"
#import "MQTextCellModel.h"
#import "MQTipsCellModel.h"
#import "MQRichTextViewModel.h"
#import "MQWebViewBubbleCellModel.h"
#import "MQToolUtil.h"
#import "MQChatViewManager.h"
#import <MeiQiaSDK/MQManager.h>
#import "MEIQIA_InputView.h"
#import "MQCellModelProtocol.h"
#import "MQVideoPlayerViewController.h"
#import "MQNotificationManager.h"

static CGFloat const kMQChatViewInputBarHeight = 80.0;
static CGFloat const kMQToolbarSendButtonSide = 32.0;

static inline UIColor *MQToolbarSendButtonActiveColor(void) {
    UIColor *styleColor = [MQChatViewConfig sharedConfig].chatViewStyle.btnTextColor;
    if (styleColor) {
        return styleColor;
    }
    return [UIColor colorWithRed:62/255.0 green:139/255.0 blue:255/255.0 alpha:1.0];
}

static inline UIColor *MQToolbarSendButtonInactiveColor(void) {
    return [UIColor colorWithRed:220/255.0 green:223/255.0 blue:228/255.0 alpha:1.0];
}

@interface MQChatViewController () <UITableViewDelegate, MQChatViewServiceDelegate, MQBottomBarDelegate, UIImagePickerControllerDelegate, MQChatTableViewDelegate, MQChatCellDelegate, MQServiceToViewInterfaceErrorDelegate,UINavigationControllerDelegate, MQEvaluationViewDelegate, MQInputContentViewDelegate, MQKeyboardControllerDelegate, MQRecordViewDelegate, MQRecorderViewDelegate,MEIQIA_InputViewDelegate>

@property(nonatomic, strong)MQChatViewService *chatViewService;

@end

@interface MQChatViewController()

@property (nonatomic, strong) id evaluateBarButtonItem;//保存隐藏的barButtonItem
@property (nonatomic, strong) MQTabInputContentView *contentView;
@property (nonatomic, strong) MQBottomBar *bottomBar;
@property (nonatomic, strong) NSLayoutConstraint *constaintInputBarHeight;
@property (nonatomic, strong) NSLayoutConstraint *constraintInputBarBottom;
@property (nonatomic, strong) MQEvaluationView *evaluationView;
@property (nonatomic, strong) MQKeyboardController *keyboardView;
@property (nonatomic, strong) MQRecordView *recordView;
@property (nonatomic, strong) MQRecorderView *displayRecordView;//只用来显示
@property (nonatomic, assign) bool sendVideoMsgStatus;
@property (nonatomic, assign) bool sendPhotoMsgStatus;

@property (nonatomic, assign) BOOL isFirstScheduleClient;

@property (nonatomic, assign) BOOL showEvaluatBarButton; // 是否显示评价按钮，需要在访客发送了消息才能显示

@property (nonatomic, assign) CGFloat lastSafeAreaInset; // 记录上一次的安全区域值

@property (nonatomic, strong) UIButton *toolbarSendButton;
@property (nonatomic, strong) NSArray<NSLayoutConstraint *> *toolbarSendButtonConstraints;

@property (nonatomic, strong) NSTimer *agentInputtingTitleTimer;
@property (nonatomic, strong) UIView *titleViewBeforeAgentInputting;
@property (nonatomic, copy) NSString *titleBeforeAgentInputting;
@property (nonatomic, assign) BOOL shouldFollowIncomingMessages;

@end

@implementation MQChatViewController {
    MQChatViewConfig *chatViewConfig;
    MQChatViewTableDataSource *tableDataSource;
    BOOL isMQSocketFailed;  //socket通信没有连接上
    NSTimeInterval sendTime;        //发送时间，用于限制发送频率
    UIView *translucentView;        //loading 的半透明层
    UIActivityIndicatorView *activityIndicatorView; //loading
    UILabel *networkStatusLable;        //网络链接不可用的提示Label
    
    BOOL shouldSendInputtingMessageToServer;
    BOOL needToBotttom;
    BOOL willDisapper; // 页面即将消失
    BOOL didTriggerLeaveChat; // 已在真实退出转场时完成一次性未读清理并停止自动已读
}

- (void)dealloc {
    // 仅创建、尚未加载的控制器没有开启会话，也不应重置其他页面的共享配置。
    if (!_chatViewService) {
        return;
    }
    BOOL hadTriggeredLeave = didTriggerLeaveChat;
    BOOL shouldMarkReadOnExit = !hadTriggeredLeave && ![_chatViewService hasPendingClientSwitch];
    [self.agentInputtingTitleTimer invalidate];
    [self removeDelegateAndObserver];
    [chatViewConfig setConfigToDefault];
    // 释放时不能通过懒加载创建输入栏并将正在销毁的 self 设为弱代理。
    if (_bottomBar) {
        [_chatViewService setCurrentInputtingText:[(MQTabInputContentView *)_bottomBar.contentView textField].text];
    }
    [self closeMeiqiaChatView];
    [MQCustomizedUIText reset];
    if (!hadTriggeredLeave) {
        [MQServiceToViewInterface willLeaveChatWithShouldCleanUnread:shouldMarkReadOnExit];
    }
    [MQServiceToViewInterface completeChat];
    [MQServiceToViewInterface insertMQGroupNotificationToConversion:nil];
}

- (instancetype)initWithChatViewManager:(MQChatViewConfig *)config {
    if (self = [super init]) {
        chatViewConfig = config;
    }
    return  self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    if (@available(iOS 13.0, *)) {
        self.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
    }
    
    [MQServiceToViewInterface prepareForChat];
    
    // Do any additional setup after loading the view.
    needToBotttom = YES;
    [self setNeedsStatusBarAppearanceUpdate];
    
    sendTime = [NSDate timeIntervalSinceReferenceDate];
    self.view.backgroundColor = [MQChatViewConfig sharedConfig].chatViewStyle.backgroundColor ?: [UIColor colorWithWhite:0.95 alpha:1];
    [self initChatTableView];
    [self initInputBar];
    [self layoutViews];
    [self initchatViewService];
    [self initTableViewDataSource];
    
    
    self.chatViewService.chatViewWidth = self.chatTableView.frame.size.width;
    
#ifdef INCLUDE_MEIQIA_SDK
    //[self updateNavBarTitle:[MQBundleUtil localizedStringForKey:@"wait_agent"]];
    isMQSocketFailed = NO;
    [self addObserver];
#endif
    
    if ([MQChatViewConfig sharedConfig].presentingAnimation == MQTransiteAnimationTypePush) {
        UIScreenEdgePanGestureRecognizer *popRecognizer = [[UIScreenEdgePanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePopRecognizer:)];
        popRecognizer.edges = UIRectEdgeLeft;
        [self.view addGestureRecognizer:popRecognizer];
    }
    
    [self presentUI];
    
    shouldSendInputtingMessageToServer = YES;
    
    if (![MQManager obtainNetIsReachable]) {
        [self showNetworkStatusViewWithText:[MQBundleUtil localizedStringForKey:@"network_connect_error"]];
    }
}

- (void)presentUI {
    
    __weak typeof(self) weakSelf = self;
    [MQPreChatFormListViewController usePreChatFormIfNeededOnViewController:self compeletion:^(NSDictionary *userInfo){

        // 询前表单界面返回的数据，如果未进入表单，则为空,如果进入表单则userInfo为表单提交信息
        /**
           {
               menu = "价格";
               target = dbd2e3a951bb7563873e9223073c5149;
               targetType = agent;
           }
         */
        NSString *targetType = userInfo[@"targetType"];
        NSString *target = userInfo[@"target"];
        NSString *menu = userInfo[@"menu"];
        NSInteger fallback = [[userInfo objectForKey:@"fallback"] integerValue];
        if ([targetType isEqualToString:@"agent"]) {
            [MQChatViewConfig sharedConfig].scheduledAgentId = target;
        } else if ([targetType isEqualToString:@"group"]) {
            [MQChatViewConfig sharedConfig].scheduledGroupId = target;
        }
        if (fallback && fallback > 0) {
            [MQChatViewConfig sharedConfig].scheduleRule = fallback;
        }
    
        if ([menu length] > 0) {
            [weakSelf.chatViewService selectedFormProblem:menu];
            // 添加 fallback 后 取消发送一条消息
//            NSMutableArray *m = [[MQChatViewConfig sharedConfig].preSendMessages mutableCopy] ?: [NSMutableArray new];
//            [m addObject:menu];
//            [MQChatViewConfig sharedConfig].preSendMessages = m;
        }
        // TODO: [MQServiceToViewInterface prepareForChat]也会初始化企业配置，这里会导致获取企业配置的接口调用两次,APP第一次初始化时会调3次
        [MQServiceToViewInterface getEnterpriseConfigInfoWithCache:NO complete:^(MQEnterprise *enterprise, NSError *e) {
            weakSelf.sendVideoMsgStatus = enterprise.configInfo.videoMsgStatus;
            // 配置 和 本地设置 都开的时候才能发送图片
            weakSelf.sendPhotoMsgStatus = enterprise.configInfo.photoMsgStatus && [MQChatViewConfig sharedConfig].enableSendImageMessage;
            // 添加操作按钮
            [weakSelf.contentView setupButtons];
            weakSelf.isFirstScheduleClient = YES;
            [weakSelf.chatViewService setClientOnline];
        }];
    } cancle:^{
        //讯前表单 左返回按钮
        [weakSelf dismissViewControllerAnimated:NO completion:^{
            [weakSelf dismissChatViewController];
        }];
    }];
    
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    
    // 更新底部安全区域约束
    CGFloat bottomSafeAreaInset = 0;
    if (@available(iOS 11.0, *)) {
        bottomSafeAreaInset = self.view.safeAreaInsets.bottom;
    }
    
    // 只有当键盘未显示且安全区域值变化时才更新约束
    if (self.keyboardView.keyboardStatus == MQKeyboardStatusHide && 
        self.constraintInputBarBottom.constant != bottomSafeAreaInset && 
        self.lastSafeAreaInset != bottomSafeAreaInset) {
        
        self.constraintInputBarBottom.constant = bottomSafeAreaInset;
        self.lastSafeAreaInset = bottomSafeAreaInset;
        [self.view layoutIfNeeded];
    }
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return [MQChatViewConfig sharedConfig].chatViewStyle.statusBarStyle;
}

- (BOOL)prefersStatusBarHidden {
    return NO;
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [[NSNotificationCenter defaultCenter] postNotificationName:MQAudioPlayerDidInterruptNotification object:nil];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    
    [self.keyboardView beginListeningForKeyboard];
}

- (BOOL)mq_isLeavingChatHierarchy {
    if (self.isMovingFromParentViewController || self.isBeingDismissed) {
        return YES;
    }
    UIViewController *ancestor = self.parentViewController;
    while (ancestor) {
        if (ancestor.isBeingDismissed || ancestor.isMovingFromParentViewController) {
            return YES;
        }
        ancestor = ancestor.parentViewController;
    }
    return NO;
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.view endEditing:YES];
    
    willDisapper = YES;
    [self.keyboardView endListeningForKeyboard];
    
    // 仅当真正退出聊天控制器层级（pop 或任意外层容器 dismiss，而非打开图片预览/相册/内置网页等子页面）时：
    // 始终立即关闭自动已读并记录退出决策；若此时仍在切换账号则跳过清未读，且后续 dealloc 沿用该退出决策不补清新账号
    if ([self mq_isLeavingChatHierarchy]) {
        didTriggerLeaveChat = YES;
        BOOL shouldCleanUnread = ![self.chatViewService hasPendingClientSwitch];
        [MQServiceToViewInterface willLeaveChatWithShouldCleanUnread:shouldCleanUnread];
        id<UIViewControllerTransitionCoordinator> coordinator = self.transitionCoordinator;
        if (coordinator) {
            __weak typeof(self) weakSelf = self;
            [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> _Nonnull context) {
                if (context.isCancelled) {
                    __strong typeof(weakSelf) strongSelf = weakSelf;
                    if (strongSelf && strongSelf->didTriggerLeaveChat) {
                        strongSelf->didTriggerLeaveChat = NO;
                        BOOL canCleanNow = ![strongSelf.chatViewService hasPendingClientSwitch];
                        [MQServiceToViewInterface cancelLeaveChatWithShouldCleanUnread:canCleanNow];
                    }
                }
            }];
        }
    }
    
    if ([MQServiceToViewInterface waitingInQueuePosition] > 0) {
        [self.chatViewService saveTextDraftIfNeeded:(UITextField *)[(MQTabInputContentView *)self.bottomBar.contentView textField]];
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    willDisapper = NO;
    if (didTriggerLeaveChat) {
        didTriggerLeaveChat = NO;
        BOOL canCleanNow = ![self.chatViewService hasPendingClientSwitch];
        [MQServiceToViewInterface cancelLeaveChatWithShouldCleanUnread:canCleanNow];
    }
    [UIView setAnimationsEnabled:YES];
    [[MQWindowUtil currentWindowForView:self.view] endEditing:YES];
    [self.chatViewService fillTextDraftToFiledIfExists:(UITextField *)[(MQTabInputContentView *)self.bottomBar.contentView textField]];
}

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

- (void)dismissChatViewController {
    if ([MQChatViewConfig sharedConfig].presentingAnimation == MQTransiteAnimationTypePush) {
        if ([[[UIDevice currentDevice] systemVersion] floatValue] >= 7) {
            [self dismissViewControllerAnimated:YES completion:nil];
        } else {
            [self.view.window.layer addAnimation:[MQTransitioningAnimation createDismissingTransiteAnimation:[MQChatViewConfig sharedConfig].presentingAnimation] forKey:nil];
            [self dismissViewControllerAnimated:NO completion:nil];
        }
    } else {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

- (void)addObserver {
#ifdef INCLUDE_MEIQIA_SDK
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(didReceiveRefreshOutgoingAvatarNotification:) name:MQChatTableViewShouldRefresh object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(didReceiveSocketStatusChangeNotification:) name:MQ_NOTIFICATION_SOCKET_STATUS_CHANGE object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(didReceiveSocketConnectFailedNotification:) name:MQ_COMMUNICATION_FAILED_NOTIFICATION object:nil];
    if (![MQNotificationManager sharedManager].handleNotification) {
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(didReceiveClickGroupNotification:) name:MQ_CLICK_GROUP_NOTIFICATION object:nil];
    }
#endif
}

- (void)removeDelegateAndObserver {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}


#pragma 初始化viewModel
- (void)initchatViewService {
    self.chatViewService = [[MQChatViewService alloc] initWithDelegate:self errorDelegate:self];
}

#pragma 初始化tableView dataSource
- (void)initTableViewDataSource {
    tableDataSource = [[MQChatViewTableDataSource alloc] initWithChatViewService: self.chatViewService];
    tableDataSource.chatCellDelegate = self;
    self.chatTableView.dataSource = tableDataSource;
}

#pragma mark - 初始化所有Views
/**
 * 初始化聊天的tableView
 */
- (void)initChatTableView {
    self.chatTableView = [[MQChatTableView alloc] initWithFrame:chatViewConfig.chatViewFrame style:UITableViewStylePlain];
    self.chatTableView.chatTableViewDelegate = self;
    if (@available(iOS 26.0, *)) {
        // Keep refresh content below the transparent navigation bar.
        self.chatTableView.clipsToBounds = YES;
    }
    
    //xlp 修复 发送消息 或者受到消息 会弹一下
    self.chatTableView.estimatedRowHeight = 0;
    self.chatTableView.estimatedSectionFooterHeight = 0;
    self.chatTableView.estimatedSectionHeaderHeight = 0;
    if (@available(iOS 15.0, *)) {
        self.chatTableView.sectionHeaderTopPadding = 0;
    }
    
    if (@available(iOS 11.0, *)) {
        self.chatTableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentAutomatic;
    }
    self.chatTableView.delegate = self;
    [self.view addSubview:self.chatTableView];
    
    __weak typeof(self) wself = self;
    [self.chatTableView setupPullRefreshWithAction:^{
        __strong typeof (wself) sself = wself;
        [sself.chatViewService startGettingHistoryMessages];
    }];
    
    [self.chatTableView.refreshView setText:[MQBundleUtil localizedStringForKey:@"pull_refresh_normal"] forStatus: MQRefreshStatusDraging];
    [self.chatTableView.refreshView setText:[MQBundleUtil localizedStringForKey:@"pull_refresh_triggered"] forStatus: MQRefreshStatusTriggered];
    [self.chatTableView.refreshView setText:[MQBundleUtil localizedStringForKey:@"no_more_messages"] forStatus: MQRefreshStatusEnd];
}

/**
 * 初始化聊天的inpur bar
 */
- (void)initInputBar {
    [self.view addSubview:self.bottomBar];
}

- (void)layoutViews {
    self.chatTableView.translatesAutoresizingMaskIntoConstraints = NO;
    self.bottomBar.translatesAutoresizingMaskIntoConstraints = NO;
    
    NSMutableArray *constrains = [NSMutableArray new];
    
    [constrains addObjectsFromArray:[self addFitWidthConstraintsToView:self.chatTableView onTo:self.view]];
    [constrains addObjectsFromArray:[self addFitWidthConstraintsToView:self.bottomBar onTo:self.view]];
    
    if (@available(iOS 26.0, *)) {
        [constrains addObject:[self.chatTableView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor]];
    } else {
        [constrains addObject:[NSLayoutConstraint constraintWithItem:self.chatTableView attribute:(NSLayoutAttributeTop) relatedBy:(NSLayoutRelationEqual) toItem:self.view attribute:(NSLayoutAttributeTop) multiplier:1 constant:0]];
    }
    [constrains addObject:[NSLayoutConstraint constraintWithItem:self.chatTableView attribute:(NSLayoutAttributeLeft) relatedBy:(NSLayoutRelationEqual) toItem:self.view attribute:(NSLayoutAttributeLeft) multiplier:1 constant:0]];
    [constrains addObject:[NSLayoutConstraint constraintWithItem:self.chatTableView attribute:(NSLayoutAttributeRight) relatedBy:(NSLayoutRelationEqual) toItem:self.view attribute:(NSLayoutAttributeRight) multiplier:1 constant:0]];
    [constrains addObject:[NSLayoutConstraint constraintWithItem:self.chatTableView attribute:(NSLayoutAttributeBottom) relatedBy:(NSLayoutRelationEqual) toItem:self.bottomBar attribute:(NSLayoutAttributeTop) multiplier:1 constant:0]];
   

    
    // 初始设置为0，稍后在viewDidLayoutSubviews中更新
    self.constraintInputBarBottom = [NSLayoutConstraint constraintWithItem:self.view attribute:(NSLayoutAttributeBottom) relatedBy:(NSLayoutRelationEqual) toItem:self.bottomBar attribute:(NSLayoutAttributeBottom) multiplier:1 constant: 0];
    
    [constrains addObject:self.constraintInputBarBottom];
    [self.view addConstraints:constrains];
    
    self.constaintInputBarHeight = [NSLayoutConstraint constraintWithItem:self.bottomBar attribute:(NSLayoutAttributeHeight) relatedBy:(NSLayoutRelationEqual) toItem:nil attribute:(NSLayoutAttributeNotAnAttribute) multiplier:1 constant:kMQChatViewInputBarHeight];
    
    [self.bottomBar addConstraint:self.constaintInputBarHeight];
    
}

- (NSArray *)addFitWidthConstraintsToView:(UIView *)innerView onTo:(UIView *)outterView {
    return @[[NSLayoutConstraint constraintWithItem:innerView attribute:NSLayoutAttributeWidth relatedBy:(NSLayoutRelationEqual) toItem:outterView attribute:(NSLayoutAttributeWidth) multiplier:1 constant:0],
    [NSLayoutConstraint constraintWithItem:innerView attribute:NSLayoutAttributeCenterX relatedBy:(NSLayoutRelationEqual) toItem:outterView attribute:(NSLayoutAttributeCenterX) multiplier:1 constant:0]];
}

#pragma 添加消息通知的observer
- (void)setNotificationObserver {
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(resignKeyboardFirstResponder:) name:MQChatViewKeyboardResignFirstResponderNotification object:nil];
}

#pragma 消息通知observer的处理函数
- (void)resignKeyboardFirstResponder:(NSNotification *)notification {
    [self.view endEditing:true];
}

#pragma mark - MQChatTableViewDelegate

- (void)didTapChatTableView:(UITableView *)tableView {
    [self.view endEditing:true];
}

- (void)tapNavigationRightBtn:(id)sender {
    [self showEvaluationAlertView];
}

- (void)tapNavigationRedirectBtn:(id)sender {
    [self.chatViewService forceRedirectToHumanAgent];
    [self showActivityIndicatorView];
}

- (void)didSelectNavigationRightButton {
    NSLog(@"点击了自定义导航栏右键，开发者可在这里增加功能。");
}

#pragma mark - UITableViewDelegate
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    id<MQCellModelProtocol> cellModel = [self.chatViewService.cellModels objectAtIndex:indexPath.row];
    return [cellModel getCellHeight];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [self.view endEditing:YES];
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    return 0.0000001;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 0.000001;
}

#pragma mark - UIScrollViewDelegate
- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
    if (scrollView == self.chatTableView) {
        self.shouldFollowIncomingMessages = NO;
    }
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
    needToBotttom = false;
}
- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    CGFloat contentH = scrollView.contentSize.height;
    CGFloat offsetY = scrollView.contentOffset.y;
    CGFloat sizeH = scrollView.bounds.size.height;
    if (offsetY > contentH - 1.5 * sizeH) {
        needToBotttom = true;
    }
}

- (void)didGetHistoryMessagesWithCommitTableAdjustment:(void(^)(void))commitTableAdjustment {
    __weak typeof(self) wself = self;
    [self.chatTableView stopAnimationCompletion:^{
        __strong typeof (wself) sself = wself;
        if (!sself) {
            return;
        }
        CGFloat oldHeight = sself.chatTableView.contentSize.height;
        commitTableAdjustment();
        CGFloat heightIncreatment = sself.chatTableView.contentSize.height - oldHeight;
        if (heightIncreatment > 0) {
            CGFloat topInset = sself.chatTableView.adjustedContentInset.top;
            CGFloat targetOffsetY = MAX(-topInset, heightIncreatment - topInset - sself.chatTableView.refreshView.bounds.size.height);
            sself.chatTableView.contentOffset = CGPointMake(0, targetOffsetY);
            [sself.chatTableView flashScrollIndicators];
        } else {
            [sself.chatTableView setLoadEnded];
        }
    }];
}

- (void)didUpdateCellModelWithIndexPath:(NSIndexPath *)indexPath needToBottom:(BOOL)toBottom {
    [self.chatTableView updateTableViewAtIndexPath:indexPath];
    toBottom ? [self chatTableViewScrollToBottomWithAnimated:false] : nil;
}

- (void)insertCellAtBottomForModelCount:(NSInteger)count {
    [self checkEvaluationBarButton];
    NSMutableArray *indexToAdd = [NSMutableArray new];
    NSInteger currentCellCount = [self.chatTableView numberOfRowsInSection: 0];
    for (int i = 0; i < count; i ++) {
        [indexToAdd addObject:[NSIndexPath indexPathForRow:currentCellCount + i inSection:0]];
    }
    [self.chatTableView insertRowsAtIndexPaths:indexToAdd withRowAnimation:(UITableViewRowAnimationBottom)];
}

- (void)insertCellAtTopForModelCount:(NSInteger)count {
    NSMutableArray *indexToAdd = [NSMutableArray new];
    for (int i = 0; i < count; i ++) {
        [indexToAdd insertObject:[NSIndexPath indexPathForRow:i inSection:0] atIndex: 0];
    }
    [self.chatTableView insertRowsAtIndexPaths:indexToAdd withRowAnimation:(UITableViewRowAnimationTop)];
}

- (void)insertCellAtCurrentIndex:(NSInteger)currentRow modelCount:(NSInteger)count {
    NSMutableArray *indexToAdd = [NSMutableArray new];
    for (int i = 0; i < count; i ++) {
        [indexToAdd addObject:[NSIndexPath indexPathForRow:currentRow + i inSection:0]];
    }

    [self.chatTableView insertRowsAtIndexPaths:indexToAdd withRowAnimation:UITableViewRowAnimationBottom];
}

- (void)removeCellAtIndex:(NSInteger)index {
    NSIndexPath *indexPath = [NSIndexPath indexPathForRow: index inSection: 0];
    [self.chatTableView deleteRowsAtIndexPaths: @[indexPath] withRowAnimation: UITableViewRowAnimationFade];
}

- (void)reloadChatTableView {
    [self.chatTableView reloadData];
}

- (void)scrollTableViewToBottomAnimated:(BOOL)animated {
    [self checkEvaluationBarButton];
    [self chatTableViewScrollToBottomWithAnimated: animated];
}

- (void)showEvaluationAlertView {
    if (!willDisapper) {
        [self.view.window endEditing:YES];
        [self.evaluationView showEvaluationAlertView];
    }
}

- (BOOL)isChatRecording {
    return [self.recordView isRecording];
}

- (void)needToDisplayLeaveComment:(BOOL)display {
    if (self.isFirstScheduleClient && display) {
        self.isFirstScheduleClient = NO;
        [self.navigationController dismissViewControllerAnimated:NO completion:nil];
        MQMessageFormViewManager *formManager = [[MQMessageFormViewManager alloc] init];
        [formManager pushMQMessageFormViewControllerInViewController:self.navigationController.presentingViewController];
    }
    self.isFirstScheduleClient = NO;
}

- (void)didScheduleClientWithViewTitle:(NSString *)viewTitle agentStatus:(MQChatAgentStatus)agentStatus{
    
    [self updateNavTitleWithAgentName:viewTitle agentStatus:agentStatus];
}

- (void)changeNavReightBtnWithAgentType:(NSString *)agentType hidden:(BOOL)hidden {
    // 隐藏 loading
    [self dismissActivityIndicatorView];
    UIBarButtonItem *item = nil;
    self.showEvaluatBarButton = NO;
    if ([agentType isEqualToString:@"bot"]) {
        __weak typeof(self) weakSelf = self;
        [MQServiceToViewInterface getIsShowRedirectHumanButtonComplete:^(BOOL isShow, NSError *error) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (isShow && strongSelf) {
                UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
                btn.frame = CGRectMake(0, 0, 30, 30);
                [btn setTitle:[MQBundleUtil localizedStringForKey:@"meiqia_redirect_sheet"] forState:UIControlStateNormal];
                btn.titleLabel.font = [MQChatViewConfig sharedConfig].chatViewStyle.navTitleFont ?: [UIFont systemFontOfSize:16.0];
                [btn addTarget:strongSelf action:@selector(tapNavigationRedirectBtn:) forControlEvents:UIControlEventTouchUpInside];
                strongSelf.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:btn];
            }
        }];
        return;
    } else if ([MQChatViewConfig sharedConfig].navBarRightButton) {
        item = [[UIBarButtonItem alloc]initWithCustomView:[MQChatViewConfig sharedConfig].navBarRightButton];
    } else {
        if (![MQChatViewConfig sharedConfig].navBarRightButton && !hidden && [MQChatViewConfig sharedConfig].enableEvaluationButton && [MQServiceToViewInterface allowActiveEvaluation]) {
            self.showEvaluatBarButton = YES;
        }
    }
    
    self.navigationItem.rightBarButtonItem = item;
}

- (void)checkEvaluationBarButton {
    if (self.showEvaluatBarButton && [self.chatViewService haveSendMessage]) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(0, 0, 30, 30);
        [btn setTitle:[MQBundleUtil localizedStringForKey:@"meiqia_evaluation_sheet"] forState:UIControlStateNormal];
        btn.titleLabel.font = [MQChatViewConfig sharedConfig].chatViewStyle.navTitleFont ?: [UIFont systemFontOfSize:16.0];
        [btn addTarget:self action:@selector(tapNavigationRightBtn:) forControlEvents:UIControlEventTouchUpInside];
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:btn];

        self.showEvaluatBarButton = NO;
    }
}

- (BOOL)isChatTableViewScrolledToBottom {
    if ([self.chatTableView isTableViewScrolledToBottom]) {
        self.shouldFollowIncomingMessages = YES;
    }
    return self.shouldFollowIncomingMessages;
}

- (void)didReceiveMessageWithShouldScrollToBottom:(BOOL)shouldScrollToBottom {
    // 使用消息插入前的滚动状态，避免新增内容撑高列表后被误判为用户正在查看历史消息
    if (shouldScrollToBottom) {
        [self chatTableViewScrollToBottomWithAnimated: YES];
    } else {
        if ([MQChatViewConfig sharedConfig].enableShowNewMessageAlert) {
            [MQToast showToast:[MQBundleUtil localizedStringForKey:@"display_new_message"] duration:1.5 window:[MQWindowUtil currentWindow]];
        }
    }
}

- (void)didReceiveAgentInputting {
    if (!self.agentInputtingTitleTimer.isValid) {
        self.titleViewBeforeAgentInputting = self.navigationItem.titleView;
        self.titleBeforeAgentInputting = self.navigationItem.title;
    }

    [self.agentInputtingTitleTimer invalidate];
    self.navigationItem.titleView = nil;
    self.navigationItem.title = [MQBundleUtil localizedStringForKey:@"agent_inputting_title"];
    self.agentInputtingTitleTimer = [NSTimer scheduledTimerWithTimeInterval:2.0
                                                                    target:self
                                                                  selector:@selector(restoreTitleAfterAgentInputting)
                                                                  userInfo:nil
                                                                   repeats:NO];
}

- (void)restoreTitleAfterAgentInputting {
    [self.agentInputtingTitleTimer invalidate];
    self.agentInputtingTitleTimer = nil;
    self.navigationItem.title = self.titleBeforeAgentInputting;
    self.navigationItem.titleView = self.titleViewBeforeAgentInputting;
    self.titleBeforeAgentInputting = nil;
    self.titleViewBeforeAgentInputting = nil;
}

- (void)showToastViewWithContent:(NSString *)content {
    [MQToast showToast:content duration:1.0 window:self.view];
}

#pragma mark - MQInputBarDelegate


- (BOOL)sendMessagePrepareWithText:(NSString *)text image:(UIImage *)image andAMRFilePath:(NSString *)filePath andVideoFilePath:(NSString *)videoPath {
    // 判断当前顾客是否正在登陆，如果正在登陆，显示禁止发送的提示
    if (self.chatViewService.clientStatus == MQStateAllocatingAgent || [NSDate timeIntervalSinceReferenceDate] - sendTime < 1) {
        NSString *alertText = self.chatViewService.clientStatus == MQStateAllocatingAgent ? @"cannot_text_client_is_onlining" : @"send_to_fast";
        [MQToast showToast:[MQBundleUtil localizedStringForKey:alertText] duration:2 window:self.view.window];
        [[(MQTabInputContentView *)self.bottomBar.contentView textField] setText:text];
        if (text.length > 0) {
            [self updateToolbarSendButtonState];
        }
        return NO;
    }
    
    if (self.chatViewService.clientStatus == MQStateUnallocatedAgent) {
        [self.view endEditing:YES];
    }
    if (text) {
        [self.chatViewService sendTextMessageWithContent:text];
    } else if (image) {
        [self.chatViewService sendImageMessageWithImage:image];
    } else if (filePath) {
        [self.chatViewService sendVoiceMessageWithAMRFilePath:filePath];
    } else if (videoPath) {
        [self.chatViewService sendVideoMessageWithFilePath:videoPath];
    }
    sendTime = [NSDate timeIntervalSinceReferenceDate];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self chatTableViewScrollToBottomWithAnimated:YES];
    });
    return YES;
}

// 发送文本消息
-(BOOL)sendTextMessage:(NSString*)text {
    // 判断当前顾客是否正在登陆，如果正在登陆，显示禁止发送的提示
    return [self sendMessagePrepareWithText:text image:nil andAMRFilePath:nil andVideoFilePath:nil];
}

-(void)sendImageWithSourceType:(UIImagePickerControllerSourceType)sourceType {
    NSString *mediaPermission = [MQChatDeviceUtil isDeviceSupportImageSourceType:(int)sourceType];
    if (!mediaPermission) {
        return;
    }
    if (![mediaPermission isEqualToString:@"ok"]) {
        [MQToast showToast:[MQBundleUtil localizedStringForKey:mediaPermission] duration:2 window:self.view];
        return;
    }
    
    // 判断当前顾客是否正在登陆，如果正在登陆，显示禁止发送的提示
    if (self.chatViewService.clientStatus == MQStateAllocatingAgent || [NSDate timeIntervalSinceReferenceDate] - sendTime < 1) {
        NSString *alertText = self.chatViewService.clientStatus == MQStateAllocatingAgent ? @"cannot_text_client_is_onlining" : @"send_to_fast";
        [MQToast showToast:[MQBundleUtil localizedStringForKey:alertText] duration:2 window:self.view];
        return ;
    }
    sendTime = [NSDate timeIntervalSinceReferenceDate];
    self.navigationController.delegate = self;
    //兼容ipad打不开相册问题，使用队列延迟
//    videoExportPreset
    [[NSOperationQueue mainQueue] addOperationWithBlock:^{
        UIImagePickerController *picker = [[UIImagePickerController alloc] init];
        picker.sourceType               = (int)sourceType;
        if (self.sendVideoMsgStatus && self.sendPhotoMsgStatus) {
            picker.mediaTypes = @[@"public.movie",@"public.image"];
        }else if (self.sendVideoMsgStatus) {
            picker.mediaTypes = @[@"public.movie"];
        }else {
            picker.mediaTypes = @[@"public.image"];
        }
//        picker.mediaTypes               = self.sendVideoMsgStatus ? @[@"public.movie",@"public.image"] : @[@"public.image"];
        picker.videoQuality             = UIImagePickerControllerQualityTypeHigh;
        picker.delegate                 = (id)self;
        picker.allowsEditing            = [MQChatViewConfig sharedConfig].enablePhotoLibraryEdit;
        if (@available(iOS 11.0, *)) {
            picker.videoExportPreset    = AVAssetExportPresetPassthrough;
        }
        picker.modalPresentationStyle   = UIModalPresentationFullScreen;
        [self presentViewController:picker animated:YES completion:nil];
    }];
}

- (void)inputContentTextDidChange:(NSString *)newString {
    if ([MQManager getCurrentState] == MQStateAllocatedAgent){

        if (shouldSendInputtingMessageToServer && newString.length > 0) {
            shouldSendInputtingMessageToServer = NO;
            [self.chatViewService sendUserInputtingWithContent:newString];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                self->shouldSendInputtingMessageToServer = YES;

            });
        }
    }
    [self updateToolbarSendButtonState];
}

#pragma mark - Toolbar send button

- (UIButton *)toolbarSendButton {
    if (!_toolbarSendButton) {
        CGFloat side = kMQToolbarSendButtonSide;
        _toolbarSendButton = [UIButton buttonWithType:UIButtonTypeCustom];
        _toolbarSendButton.frame = CGRectMake(0, 0, side, side);
        UIColor *backgroundColor = MQToolbarSendButtonInactiveColor();
        _toolbarSendButton.backgroundColor = backgroundColor;
        _toolbarSendButton.layer.cornerRadius = side / 2.0;
        _toolbarSendButton.layer.masksToBounds = YES;
        UIImage *arrowImage = nil;
        if (@available(iOS 13.0, *)) {
            arrowImage = [UIImage systemImageNamed:@"arrow.up"];
        }
        if (!arrowImage) {
            arrowImage = [[self class] mq_toolbarSendArrowImage];
        }
        arrowImage = [arrowImage imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        [_toolbarSendButton setImage:arrowImage forState:UIControlStateNormal];
        _toolbarSendButton.tintColor = [UIColor whiteColor];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        _toolbarSendButton.imageEdgeInsets = UIEdgeInsetsMake(6, 6, 6, 6);
#pragma clang diagnostic pop
        [_toolbarSendButton addTarget:self action:@selector(toolbarSendButtonTapped) forControlEvents:UIControlEventTouchUpInside];
        _toolbarSendButton.enabled = NO;
    }
    return _toolbarSendButton;
}

- (void)toolbarSendButtonTapped {
    if (![MQChatViewConfig sharedConfig].chatViewStyle.enableSendButton) {
        return;
    }
    MQTabInputContentView *contentView = (MQTabInputContentView *)self.bottomBar.contentView;
    NSString *text = contentView.textField.text ?: @"";
    NSString *trimmed = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        return;
    }
    if (![self handleSendMessageAbility]) {
        return;
    }
    BOOL didSend = [self sendTextMessage:text];
    if (didSend) {
        contentView.textField.text = @"";
    }
    [self updateToolbarSendButtonState];
}

- (void)updateToolbarSendButtonState {
    if (![MQChatViewConfig sharedConfig].chatViewStyle.enableSendButton) {
        return;
    }
    if (!_toolbarSendButton) {
        return;
    }
    NSString *text = [(MQTabInputContentView *)self.bottomBar.contentView textField].text ?: @"";
    NSString *trimmed = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    BOOL hasContent = trimmed.length > 0;
    _toolbarSendButton.enabled = hasContent;
    _toolbarSendButton.alpha = 1.0;
    _toolbarSendButton.backgroundColor = hasContent ? MQToolbarSendButtonActiveColor() : MQToolbarSendButtonInactiveColor();
    _toolbarSendButton.imageView.alpha = 1.0;
}

- (void)configureToolbarSendButtonPosition {
    if (![MQChatViewConfig sharedConfig].chatViewStyle.enableSendButton) {
        [self removeToolbarSendButtonFromInputBar];
        return;
    }
    UIButton *sendButton = [self toolbarSendButton];
    if (sendButton.superview != self.bottomBar) {
        [sendButton removeFromSuperview];
        sendButton.translatesAutoresizingMaskIntoConstraints = NO;
        if (self.toolbarSendButtonConstraints.count > 0) {
            [NSLayoutConstraint deactivateConstraints:self.toolbarSendButtonConstraints];
            self.toolbarSendButtonConstraints = nil;
        }
        [self.bottomBar addSubview:sendButton];
        NSLayoutConstraint *bottom = [sendButton.bottomAnchor constraintEqualToAnchor:self.bottomBar.buttonGroupBar.bottomAnchor constant:-8];
        NSLayoutConstraint *trailing = [sendButton.trailingAnchor constraintEqualToAnchor:self.bottomBar.trailingAnchor constant:-12];
        NSLayoutConstraint *width = [sendButton.widthAnchor constraintEqualToConstant:kMQToolbarSendButtonSide];
        NSLayoutConstraint *height = [sendButton.heightAnchor constraintEqualToConstant:kMQToolbarSendButtonSide];
        self.toolbarSendButtonConstraints = @[bottom, trailing, width, height];
        [NSLayoutConstraint activateConstraints:self.toolbarSendButtonConstraints];
    }
    CGFloat padding = kMQToolbarSendButtonSide + 14.0;
    [self.bottomBar setButtonGroupRightPadding:padding];
}

- (void)removeToolbarSendButtonFromInputBar {
    if (self.toolbarSendButtonConstraints.count > 0) {
        [NSLayoutConstraint deactivateConstraints:self.toolbarSendButtonConstraints];
        self.toolbarSendButtonConstraints = nil;
    }
    if (self.toolbarSendButton.superview) {
        [self.toolbarSendButton removeFromSuperview];
    }
    [self.bottomBar setButtonGroupRightPadding:0];
}

+ (UIImage *)mq_toolbarSendArrowImage {
    CGSize size = CGSizeMake(22, 22);
    CGFloat lineWidth = 2.0;
    UIGraphicsBeginImageContextWithOptions(size, NO, 0);
    UIBezierPath *path = [UIBezierPath bezierPath];
    path.lineWidth = lineWidth;
    CGFloat centerX = size.width / 2.0;
    CGFloat bottomY = size.height - lineWidth;
    CGFloat topY = lineWidth;
    [path moveToPoint:CGPointMake(centerX, bottomY)];
    [path addLineToPoint:CGPointMake(centerX, topY)];
    CGFloat wing = 6.0;
    [path moveToPoint:CGPointMake(centerX, topY)];
    [path addLineToPoint:CGPointMake(centerX - wing, topY + wing)];
    [path moveToPoint:CGPointMake(centerX, topY)];
    [path addLineToPoint:CGPointMake(centerX + wing, topY + wing)];
    [[UIColor whiteColor] setStroke];
    [path stroke];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image ?: [UIImage new];
}

- (void)chatTableViewScrollToBottomWithAnimated:(BOOL)animated {
    NSInteger cellCount = [self.chatTableView numberOfRowsInSection:0];
    if (cellCount > 0) {
        [self.chatTableView scrollToRowAtIndexPath:[NSIndexPath indexPathForRow: cellCount - 1 inSection:0] atScrollPosition:UITableViewScrollPositionBottom animated:animated];
    }
}

- (void)beginRecord:(CGPoint)point {
    if (TARGET_IPHONE_SIMULATOR){
        [MQToast showToast:[MQBundleUtil localizedStringForKey:@"simulator_not_support_microphone"] duration:2 window:self.view];
        [self.displayRecordView reUI];
        return;
    }
    
    // 判断当前顾客是否正在登陆，如果正在登陆，显示禁止发送的提示
    if (self.chatViewService.clientStatus == MQStateAllocatingAgent || [NSDate timeIntervalSinceReferenceDate] - sendTime < 1) {
        NSString *alertText = self.chatViewService.clientStatus == MQStateAllocatingAgent ? @"cannot_text_client_is_onlining" : @"send_to_fast";
        [MQToast showToast:[MQBundleUtil localizedStringForKey:alertText] duration:2 window:self.view];
        [self.displayRecordView reUI];
        return ;
    }
    sendTime = [NSDate timeIntervalSinceReferenceDate];
    //停止播放的通知
    [[NSNotificationCenter defaultCenter] postNotificationName:MQAudioPlayerDidInterruptNotification object:nil];
    
    //判断是否开启了语音权限
    if ([[[UIDevice currentDevice] systemVersion] floatValue] >= 7.0) {
        //首先记录点击语音的时间，如果第一次授权，则确定授权的时间会较长，这时不应该初始化record view
        CGFloat tapVoiceTimeInMilliSeconds = [NSDate timeIntervalSinceReferenceDate] * 1000;
        [MQChatDeviceUtil isDeviceSupportMicrophoneWithPermission:^(BOOL permission) {
            CGFloat getPermissionTimeInMilliSeconds = [NSDate timeIntervalSinceReferenceDate] * 1000;
            if (getPermissionTimeInMilliSeconds - tapVoiceTimeInMilliSeconds > 100) {
                [self.displayRecordView reUI];
                return ;
            }
            if (permission) {
                [self startRecord];
            } else {
                [self.displayRecordView reUI];
                [MQToast showToast:[MQBundleUtil localizedStringForKey:@"microphone_denied"] duration:2 window:self.view];
            }
        }];
    } else {
        [self startRecord];
    }
}

- (void)startRecord {
    [self.recordView reDisplayRecordView];
    [self.recordView startRecording];
    if (![self.recordView isRecording]) {
        [self.displayRecordView reUI];
        return;
    }
    [self.displayRecordView syncRecordStartTime];
}

- (void)finishRecord:(CGPoint)point {
    [self.recordView stopRecord];
    [self didEndRecord];
}

- (void)cancelRecord:(CGPoint)point {
    [self.recordView cancelRecording];
    [self didEndRecord];
}

- (void)changedRecordViewToCancel:(CGPoint)point {
    self.recordView.revoke = true;
}

- (void)changedRecordViewToNormal:(CGPoint)point {
    self.recordView.revoke = false;
}

- (void)didEndRecord {
    
}

#pragma MQRecordViewDelegate
- (void)didFinishRecordingWithAMRFilePath:(NSString *)filePath {
    [self.displayRecordView reUI];
    [self sendMessagePrepareWithText:nil image:nil andAMRFilePath:filePath andVideoFilePath:nil];
}

- (void)didUpdateVolumeInRecordView:(UIView *)recordView volume:(CGFloat)volume {
    [self.displayRecordView changeVolumeLayerDiameter:volume];
}

#pragma UIImagePickerControllerDelegate
-(void)imagePickerController:(UIImagePickerController*)picker didFinishPickingMediaWithInfo:(NSDictionary *)info{
    NSString *type          = [info objectForKey:UIImagePickerControllerMediaType];
    //当选择的类型是图片
    if ([type isEqualToString:@"public.image"]) {
        // 图片
        UIImage *image          =  [MQImageUtil resizeImage:[MQImageUtil fixrotation:[info objectForKey:[MQChatViewConfig sharedConfig].enablePhotoLibraryEdit ? UIImagePickerControllerEditedImage : UIImagePickerControllerOriginalImage]]maxSize:CGSizeMake(1000, 1000)];
        [picker dismissViewControllerAnimated:YES completion:^{
    //        [self.chatViewService sendImageMessageWithImage:image];
    //        [self chatTableViewScrollToBottomWithAnimated:true];
            [self sendMessagePrepareWithText:nil image:image andAMRFilePath:nil andVideoFilePath:nil];
        }];
        return;
    } else if ([type isEqualToString:@"public.movie"]) {
        // 视频
        NSURL *videoUrl = [info objectForKey:UIImagePickerControllerMediaURL];
        if (videoUrl) {
            float videoSize = [MQChatFileUtil getfileSizeAtPath:[videoUrl path]];
            if (videoSize > 400 * 1024 * 1024) {
                [MQToast showToast:[MQBundleUtil localizedStringForKey:@"display_video_more_than_limit"] duration:2 window:[MQWindowUtil currentWindow]];
                [MQChatFileUtil deleteFileAtPath:[videoUrl path]];
                return;
            }
            NSString *resultPath = [MQChatFileUtil saveVideoSourceWith:videoUrl];
            if (resultPath) {
                [self sendMessagePrepareWithText:nil image:nil andAMRFilePath:nil andVideoFilePath:resultPath];
            }
        }
    }
    [picker dismissViewControllerAnimated:YES completion:nil];
}

-(void)imagePickerControllerDidCancel:(UIImagePickerController *)picker{
    [picker dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark - UINavigationControllerDelegate
-(void)navigationController:(UINavigationController *)navigationController
     willShowViewController:(UIViewController *)viewController
                   animated:(BOOL)animated
{
    self.navigationController.delegate = nil;
}

#pragma MQChatCellDelegate
- (void)showToastViewInCell:(UITableViewCell *)cell toastText:(NSString *)toastText {
    [MQToast showToast:toastText duration:1.0 window:self.view];
}

- (void)resendMessageInCell:(UITableViewCell *)cell resendData:(NSDictionary *)resendData {
    if (resendData.count == 0) {
        return;
    }

    //先删除之前的消息
    __block NSInteger messageIndex = NSNotFound;
    NSString *messageId = resendData[@"messageId"];
    id<MQCellModelProtocol> messageModel = resendData[@"messageModel"];
    if (messageId.length > 0) {
        [self.chatViewService.cellModels enumerateObjectsUsingBlock:^(id<MQCellModelProtocol> model, NSUInteger index, BOOL *stop) {
            if ([[model getCellMessageId] isEqualToString:messageId]) {
                messageIndex = index;
                *stop = YES;
            }
        }];
    }
    if (messageIndex == NSNotFound && messageModel) {
        messageIndex = [self.chatViewService.cellModels indexOfObjectIdenticalTo:messageModel];
    }
    if (messageIndex == NSNotFound && cell) {
        NSIndexPath *indexPath = [self.chatTableView indexPathForCell:cell];
        messageIndex = indexPath ? indexPath.row : NSNotFound;
    }
    if (messageIndex == NSNotFound) {
        return;
    }
    [self.chatViewService resendMessageAtIndex:messageIndex resendData:resendData];
    [self chatTableViewScrollToBottomWithAnimated:true];
}

- (void)replaceTipCell:(UITableViewCell *)cell {
    
}

- (void)reloadCellAsContentUpdated:(UITableViewCell *)cell messageId:(NSString *)messageId {
    [self.chatTableView reloadData];
    [self.chatTableView layoutIfNeeded];
    if (needToBotttom) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
        NSIndexPath* indexPath = [NSIndexPath indexPathForRow: ([weakSelf.chatTableView numberOfRowsInSection:([weakSelf.chatTableView numberOfSections]-1)]-1) inSection:([weakSelf.chatTableView numberOfSections]-1)];
        [weakSelf.chatTableView scrollToRowAtIndexPath:indexPath atScrollPosition:UITableViewScrollPositionBottom animated:false];
        });
    }
}

- (void)deleteCell:(UITableViewCell *)cell withTipMsg:(NSString *)tipMsg enableLinesDisplay:(BOOL)enable{
    NSIndexPath *indexPath = [self.chatTableView indexPathForCell:cell];
    [self.chatViewService deleteMessageAtIndex:indexPath.row withTipMsg:tipMsg enableLinesDisplay:enable];
    [self chatTableViewScrollToBottomWithAnimated:true];
}


- (void)didSelectMessageInCell:(UITableViewCell *)cell messageContent:(NSString *)content selectedContent:(NSString *)selectedContent {
    
}

- (void)evaluateBotAnswer:(BOOL)isUseful messageId:(NSString *)messageId {
    if ([self handleSendMessageAbility]) {
        [self.chatViewService evaluateBotAnswer:isUseful messageId:messageId];
    }
}

- (void)collectionOperationIndex:(int)index messageId:(NSString *)messageId {
    [self.chatViewService collectionOperationIndex:index messageId:messageId];
}

- (void)didTapMenuWithText:(NSString *)menuText {
    //去掉 menu 的序号后，主动发送该 menu 消息
    NSString *sendText = menuText;
    NSRange orderRange = [menuText rangeOfString:@". "];
    if (orderRange.location != NSNotFound) {
        // 如果有序号格式（如 "1. 问题文本"），去掉序号部分
        sendText = [menuText substringFromIndex:orderRange.location+2];
    }
    // 如果没有序号格式，直接使用原始文本
    
    if ([self handleSendMessageAbility]) {
        [self.chatViewService sendTextMessageWithContent:sendText];
        [self chatTableViewScrollToBottomWithAnimated:YES];
    }
}

- (void)didTapGuideWithText:(NSString *)guideText {
    if ([self handleSendMessageAbility]) {
        [self.chatViewService sendTextMessageWithContent:guideText];
        [self chatTableViewScrollToBottomWithAnimated:YES];
    }
}

- (void)didTapReplyBtn {
    if ([MQServiceToViewInterface enableLeaveComment]) {
        [self showMQMessageForm];
    }
}

- (void)didTapBotRedirectBtn {
    [self tapNavigationRedirectBtn:nil];
}

- (void)didTapMessageInCell:(UITableViewCell *)cell {
    NSIndexPath *indexPath = [self.chatTableView indexPathForCell:cell];
    [self.chatViewService didTapMessageCellAtIndex:indexPath.row];
}

- (void)showPlayVideoControllerWith:(NSString *)videoLocalPath serverPath:(NSString *)videoServer {
    MQVideoPlayerViewController *playerVC = [[MQVideoPlayerViewController alloc] initPlayerWithLocalPath:videoLocalPath serverPath:videoServer];
    [self presentViewController:playerVC animated:YES completion:nil];
}

- (void)didTapProductCardMessage:(MQProductCardMessage *)productCard {
    [chatViewConfig handleProductCardTapWithMessage:productCard];
}

- (void)didTapProductCard:(NSString *)productUrl {
    MQProductCardMessage *fallbackCard = [[MQProductCardMessage alloc] initWithPictureUrl:nil
                                                                                    title:nil
                                                                              description:nil
                                                                               productUrl:productUrl
                                                                            andSalesCount:0];
    [chatViewConfig handleProductCardTapWithMessage:fallbackCard];
}

#pragma MQEvaluationViewDelegate
- (void)didSelectLevel:(NSInteger)level comment:(NSString *)comment {
    [self.chatViewService sendEvaluationLevel:level comment:comment];
}

#ifdef INCLUDE_MEIQIA_SDK
#pragma MQServiceToViewInterfaceErrorDelegate 后端返回的数据的错误委托方法
- (void)getLoadHistoryMessageError {
    //    [self.chatTableView finishLoadingTopRefreshViewWithCellNumber:0 isLoadOver:YES];
    [self.chatTableView stopAnimationCompletion:^{
        
//        [MQToast showToast:[MQBundleUtil localizedStringForKey:@"load_history_message_error"] duration:1.0 window:self.view];

        //后端获取信息失败，取消错误信息提示，从数据库获取历史消息
        [self.chatViewService startGettingDateBaseHistoryMessages];
        
    }];
}

/**
 *  根据是否正在分配客服，更新导航栏title
 */
- (void)updateNavTitleWithAgentName:(NSString *)agentName agentStatus:(MQChatAgentStatus)agentStatus {
    //如果开发者设定了 title ，则不更新 title
    if ([MQChatViewConfig sharedConfig].navTitleText) {
        return;
    }
    UIView *titleView = [UIView new];
    UILabel *titleLabel = [UILabel new];
    titleLabel.text = agentName;
    
    UIFont *font = [MQChatViewConfig sharedConfig].chatViewStyle.navTitleFont ?: [[UINavigationBar appearance].titleTextAttributes objectForKey:NSFontAttributeName] ?: [UIFont systemFontOfSize:16.0];
    UIColor *color = [MQChatViewConfig sharedConfig].navTitleColor ?: [[UINavigationBar appearance].titleTextAttributes objectForKey:NSForegroundColorAttributeName];
    titleLabel.font = font;
    titleLabel.textColor = color;
    CGFloat titleHeight = [MQStringSizeUtil getHeightForText:@"客服" withFont:titleLabel.font andWidth:self.view.frame.size.width];
    CGFloat titleWidth = [MQStringSizeUtil getWidthForText:agentName withFont:titleLabel.font andHeight:titleHeight];
    UIImageView *statusImageView = [UIImageView new];
    switch (agentStatus) {
        case MQChatAgentStatusOnDuty:
            statusImageView.image = [MQAssetUtil agentOnDutyImage];
            break;
        case MQChatAgentStatusOffDuty:
            statusImageView.image = [MQAssetUtil agentOffDutyImage];
            break;
        case MQChatAgentStatusOffLine:
            statusImageView.image = [MQAssetUtil agentOfflineImage];
            break;
        default:
            break;
    }
    
    if ([titleLabel.text isEqualToString:[MQBundleUtil localizedStringForKey:@"no_agent_title"]] || [MQServiceToViewInterface waitingInQueuePosition] > 0) {
        statusImageView.image = nil;
    }
    CGFloat maxTitleViewWidth = [[UIScreen mainScreen] bounds].size.width - 2 * 50;
    CGFloat statusImageWidth = statusImageView.image.size.width;
    CGFloat titleLabelOriginX = statusImageWidth + 8;
    CGFloat titleLabelWidth =  titleLabelOriginX + titleWidth > maxTitleViewWidth ? maxTitleViewWidth - (statusImageView.image.size.width + 8) : titleWidth;
    
    statusImageView.frame = CGRectMake(0, titleHeight/2 - statusImageView.image.size.height/2, statusImageWidth, statusImageView.image.size.height);
    titleLabel.frame = CGRectMake(titleLabelOriginX, 0, titleLabelWidth, titleHeight);
    titleView.frame = CGRectMake(0, 0, titleLabelOriginX + titleLabelWidth, titleHeight);
    [titleView addSubview:statusImageView];
    [titleView addSubview:titleLabel];
    self.navigationItem.titleView = titleView;
}

- (void)didReceiveSocketConnectFailedNotification:(NSNotification *)notification {
    isMQSocketFailed = YES;
    if (![MQManager obtainNetIsReachable]) {
        [self showNetworkStatusViewWithText:[MQBundleUtil localizedStringForKey:@"network_connect_error"]];
    } else {
        [self showNetworkStatusViewWithText:[MQBundleUtil localizedStringForKey:@"network_connect_warning"]];
    }
}

- (void)didReceiveClickGroupNotification:(NSNotification *)notification {
    [self.chatViewService setClientOnline];
}

- (void)didReceiveSocketStatusChangeNotification:(NSNotification *)notification {
    if (notification.userInfo) {
        NSString *status = [notification.userInfo objectForKey:MQ_NOTIFICATION_SOCKET_STATUS_CHANGE];
        id reason = [notification.userInfo objectForKey:@"reason"];
        if ([status isEqualToString:SOCKET_STATUS_CONNECTED]) {
            isMQSocketFailed = NO;
            [self dismissNetworkStatusView];
        } else if ([status isEqualToString:SOCKET_STATUS_DISCONNECTED]) {
            isMQSocketFailed = YES;
            if (![MQManager obtainNetIsReachable]) {
                                [self showNetworkStatusViewWithText:[MQBundleUtil localizedStringForKey:@"network_connect_error"]];
            } else if (reason && ![reason isEqual:[NSNull null]] && [@"autoconnect fail" isEqualToString:reason]) {
                                [self showNetworkStatusViewWithText:[MQBundleUtil localizedStringForKey:@"network_connect_warning"]];
            }
        }
    }
}

- (void)didReceiveRefreshOutgoingAvatarNotification:(NSNotification *)notification {
    if ([notification.object isKindOfClass:[UIImage class]]) {
        [self.chatViewService refreshOutgoingAvatarWithImage:notification.object];
    }
}

- (void)closeMeiqiaChatView {
    if ([self.navigationItem.title isEqualToString:[MQBundleUtil localizedStringForKey:@"no_agent_title"]]) {
        [self.chatViewService dismissingChatViewController];
    }
}

#pragma mark - rotation

#if __IPHONE_OS_VERSION_MIN_REQUIRED < __IPHONE_8_0
- (void)didRotateFromInterfaceOrientation:(UIInterfaceOrientation)fromInterfaceOrientation {
    [self updateTableCells];
    [self.view endEditing:YES];
    
}
#else
#endif

// ios8以上系统的横屏的事件
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> context) {
    } completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        [self updateTableCells];
    }];
    [self.view endEditing:YES];
}


- (void)updateTableCells {
    self.chatViewService.chatViewWidth = self.chatTableView.frame.size.width;
    [self.chatViewService updateCellModelsFrame];
    [self.chatTableView reloadData];
}

#pragma mark - input content view deletate

- (void)inputContentView:(MQInputContentView *)inputContentView userObjectChange:(NSObject *)object {
    self.bottomBar.buttonGroupBar.buttons = [NSMutableArray new];
    CGRect rect = CGRectMake(0, 0, 40, 40);
    UIButton *recorderBtn  = [[UIButton alloc] initWithFrame:rect];
    [recorderBtn setImage: [MQChatViewConfig sharedConfig].chatViewStyle.voiceSenderImage forState:(UIControlStateNormal)];
    if ([MQChatViewConfig sharedConfig].chatViewStyle.voiceSenderHighlightedImage) {
        [recorderBtn setImage: [MQChatViewConfig sharedConfig].chatViewStyle.voiceSenderHighlightedImage forState:UIControlStateHighlighted];
    }
    [recorderBtn addTarget:self action:@selector(showRecorder) forControlEvents:(UIControlEventTouchUpInside)];
    
    UIButton *cameraBtn  = [[UIButton alloc] initWithFrame:rect];
    [cameraBtn setImage: [MQChatViewConfig sharedConfig].chatViewStyle.cameraSenderImage forState:(UIControlStateNormal)];
    if ([MQChatViewConfig sharedConfig].chatViewStyle.cameraSenderHighlightedImage) {
        [cameraBtn setImage: [MQChatViewConfig sharedConfig].chatViewStyle.cameraSenderHighlightedImage forState:UIControlStateHighlighted];
    }
    [cameraBtn addTarget:self action:@selector(camera) forControlEvents:(UIControlEventTouchUpInside)];
    
    UIButton *imageRoll  = [[UIButton alloc] initWithFrame:rect];
    [imageRoll setImage: [MQChatViewConfig sharedConfig].chatViewStyle.photoSenderImage forState:(UIControlStateNormal)];
    if ([MQChatViewConfig sharedConfig].chatViewStyle.photoSenderHighlightedImage) {
        [imageRoll setImage: [MQChatViewConfig sharedConfig].chatViewStyle.photoSenderHighlightedImage forState:UIControlStateHighlighted];
    }
    [imageRoll addTarget:self action:@selector(imageRoll) forControlEvents:(UIControlEventTouchUpInside)];
    
    UIButton *emoji  = [[UIButton alloc] initWithFrame:rect];
    [emoji setImage:[MQChatViewConfig sharedConfig].chatViewStyle.emojiSenderImage forState:(UIControlStateNormal)];
    if ([MQChatViewConfig sharedConfig].chatViewStyle.emojiSenderHighlightedImage) {
        [emoji setImage: [MQChatViewConfig sharedConfig].chatViewStyle.emojiSenderHighlightedImage forState:UIControlStateHighlighted];
    }
    [emoji addTarget:self action:@selector(emoji) forControlEvents:(UIControlEventTouchUpInside)];
    
//    UIButton *send  = [[UIButton alloc] initWithFrame:rect];
//    [send setImage:[MQAssetUtil imageFromBundleWithName:@"emoji"] forState:(UIControlStateNormal)];
//    [send addTarget:self action:@selector(send) forControlEvents:(UIControlEventTouchUpInside)];

    if ([MQChatViewConfig sharedConfig].enableSendVoiceMessage) {
        [self.bottomBar.buttonGroupBar addButton:recorderBtn];
    }
    
    // 可以发视频或者可以发图片才添加拍照按钮
    if (self.sendVideoMsgStatus || self.sendPhotoMsgStatus) {
        [self.bottomBar.buttonGroupBar addButton:cameraBtn];
    }
    if (self.sendPhotoMsgStatus) {
        [self.bottomBar.buttonGroupBar addButton:imageRoll];
    }
    
    if ([MQChatViewConfig sharedConfig].enableSendEmoji) {
        [self.bottomBar.buttonGroupBar addButton:emoji];
    }
    
    if ([MQChatViewConfig sharedConfig].chatViewStyle.enableSendButton) {
        [self configureToolbarSendButtonPosition];
        [self updateToolbarSendButtonState];
    } else {
        [self removeToolbarSendButtonFromInputBar];
    }
}

- (BOOL)handleSendMessageAbility {
    
    //xlp 检测网络 排除断网状态还能发送信息
    if (![MQManager obtainNetIsReachable] || isMQSocketFailed) {
        [[(MQTabInputContentView *)self.bottomBar.contentView textField] resignFirstResponder];
        [MQToast showToast:[MQBundleUtil localizedStringForKey:@"meiqia_communication_failed"] duration:2.0 window:self.view];
        return NO;
    }
        
    
    //xlp 旧的: waitingInQueuePosition>0 && getCurrentAgent].privilege != MQAgentPrivilegeBot  改为 waitingInQueuePosition>0
    if ([MQServiceToViewInterface waitingInQueuePosition] > 0 && [MQServiceToViewInterface getCurrentAgent].privilege != MQAgentPrivilegeBot) {
        [self.view.window endEditing:YES];
        [MQToast showToast:[MQBundleUtil localizedStringForKey:@"waiting_agent_send_message"] duration:2.5 window:self.view.window];
        
        [MQServiceToViewInterface getClientQueuePositionComplete:^(NSInteger position, NSError *error) {
            //从后台获取 position 然后保存到本地
        }];
        return NO;
    }
    
    // 判断当前顾客是否正在登陆，如果正在登陆，显示禁止发送的提示
    if (self.chatViewService.clientStatus == MQStateAllocatingAgent) {
        NSString *alertText = @"cannot_text_client_is_onlining";
        [MQToast showToast:[MQBundleUtil localizedStringForKey:alertText] duration:2 window:[MQWindowUtil currentWindow]];
        
        return NO;
    }
    return YES;
}

- (void)showRecorder {
    if ([self handleSendMessageAbility]) {
        if (self.bottomBar.isFirstResponder) {
            [self.bottomBar resignFirstResponder];
        }else{
            self.bottomBar.inputView = self.displayRecordView;
            [self.bottomBar becomeFirstResponder];
        }
    }
}

- (void)camera {
    if ([self handleSendMessageAbility]) {
        [self sendImageWithSourceType:(UIImagePickerControllerSourceTypeCamera)];
    }
}

- (void)imageRoll {
    if ([self handleSendMessageAbility]) {
        [self sendImageWithSourceType:(UIImagePickerControllerSourceTypePhotoLibrary)];
    }
}

- (void)emoji {
    if ([self handleSendMessageAbility]) {
        MQGrowingTextView *textField = [(MQTabInputContentView *)self.bottomBar.contentView textField];
        if (textField.isFirstResponder && [textField.inputView isKindOfClass:[MEIQIA_InputView class]]) {
            textField.inputView = nil;
            [textField reloadInputViews];
        } else {
            // 获取当前安全区高度
            CGFloat bottomSafeAreaInset = 0;
            if (@available(iOS 11.0, *)) {
                bottomSafeAreaInset = self.view.safeAreaInsets.bottom;
            }
            
            // 使用实际安全区高度而不是硬编码值
            CGFloat emojiViewHeight = emojikeyboardHeight + bottomSafeAreaInset;
            
            MEIQIA_InputView *mmView = [[MEIQIA_InputView alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width, emojiViewHeight)];
            mmView.inputViewDelegate = self;
            textField.inputView = mmView;
            
            if (textField.isFirstResponder) {
                [textField reloadInputViews];
            } else {
                [textField becomeFirstResponder];
            }
        }
    }
}

- (BOOL)inputContentViewShouldReturn:(MQInputContentView *)inputContentView content:(NSString *)content userObject:(NSObject *)object {
    
    if ([content length] > 0) {
        if ([self handleSendMessageAbility]) {
            [self sendTextMessage:content];
            return YES;
        } else {
            return NO;
        }
    }
    return YES;
}

- (BOOL)inputContentViewShouldBeginEditing:(MQInputContentView *)inputContentView {
    
    //xlp 检测网络 排除断网状态还能发送信息
    if (![MQManager obtainNetIsReachable] || isMQSocketFailed) {
        [MQToast showToast:[MQBundleUtil localizedStringForKey:@"meiqia_communication_failed"] duration:2.0 window:self.view];
        return NO;
    }
    return YES;
}

#pragma mark - inputbar delegate

- (void)inputBar:(MQBottomBar *)inputBar willChangeHeight:(CGFloat)height {
    if (height > kMQChatViewInputBarHeight) {
        CGFloat diff = height - self.constaintInputBarHeight.constant;
        if (diff < self.chatTableView.contentInset.top + self.self.chatTableView.contentSize.height) {
            self.chatTableView.contentOffset = CGPointMake(self.chatTableView.contentOffset.x, self.chatTableView.contentOffset.y + diff);
        }
        
        [self changeInputBarHeightConstraintConstant:height];
    }else{
        [self changeInputBarHeightConstraintConstant:kMQChatViewInputBarHeight];
    }
}

- (void)changeInputBarHeightConstraintConstant:(CGFloat)height {
    self.constaintInputBarHeight.constant = height;
    
    self.keyboardView.keyboardTriggerPoint = CGPointMake(0, height);
    [self.view setNeedsUpdateConstraints];
    [self.view layoutIfNeeded];
}

- (void)changeInputBarBottomLayoutGuideConstant:(CGFloat)height {
    // 获取当前安全区高度
    CGFloat bottomSafeAreaInset = 0;
    if (@available(iOS 11.0, *)) {
        bottomSafeAreaInset = self.view.safeAreaInsets.bottom;
    }
    
    // 键盘隐藏时，恢复到记录的安全区高度
    if (height == 0) {
        // 使用记录的安全区高度或当前安全区高度
        height = self.lastSafeAreaInset > 0 ? self.lastSafeAreaInset : bottomSafeAreaInset;
    } else if (height == emojikeyboardHeight) {
        // 表情键盘显示时，始终添加安全区高度，无论是否是 iPhone X 及以上机型
        height += bottomSafeAreaInset;
    }
    
    self.constraintInputBarBottom.constant = height;
    
    [self.view setNeedsUpdateConstraints];
    [self.view layoutIfNeeded];
}

#pragma mark - keyboard controller delegate
- (void)keyboardController:(MQKeyboardController *)keyboardController keyboardChangeFrame:(CGRect)keyboardFrame isImpressionOfGesture:(BOOL)isImpressionOfGesture {
    
    // 获取安全区高度
    CGFloat bottomSafeAreaInset = 0;
    if (@available(iOS 11.0, *)) {
        bottomSafeAreaInset = self.view.safeAreaInsets.bottom;
    }
    
    // 计算视图高度，考虑导航条的半透明性
    CGFloat viewHeight = self.navigationController.navigationBar.translucent ? 
        CGRectGetMaxY(self.view.frame) : 
        CGRectGetMaxY(self.view.frame) - MQToolUtil.kMQObtainNaviHeight;
    
    // 判断是否是表情键盘
    BOOL isEmojiKeyboard = NO;
    MQGrowingTextView *textField = [(MQTabInputContentView *)self.bottomBar.contentView textField];
    if ((textField.isFirstResponder && [textField.inputView isKindOfClass:[MEIQIA_InputView class]]) ||
        (self.bottomBar.isFirstResponder && [self.bottomBar.inputView isKindOfClass:[MEIQIA_InputView class]])) {
        isEmojiKeyboard = YES;
    }
    
    // 计算距离底部的高度
    CGFloat heightFromBottom = MAX(0.0, viewHeight - CGRectGetMinY(keyboardFrame));
    
    // 如果是表情键盘，确保添加安全区高度
    if (isEmojiKeyboard && heightFromBottom > 0 && heightFromBottom <= emojikeyboardHeight) {
        heightFromBottom = emojikeyboardHeight + bottomSafeAreaInset;
    }
    
    if (!isImpressionOfGesture) {
        // 计算内容偏移量
        CGFloat diff = 0;
        if (MQToolUtil.kMQObtainDeviceVersionIsIphoneX) {
            diff = heightFromBottom - self.constraintInputBarBottom.constant + (heightFromBottom == 0 ? bottomSafeAreaInset : 0);
        } else {
            diff = heightFromBottom - self.constraintInputBarBottom.constant;
        }
        
        // 更新内容偏移
        if (diff < self.chatTableView.contentInset.top + self.chatTableView.contentSize.height) {
            self.chatTableView.contentOffset = CGPointMake(self.chatTableView.contentOffset.x, self.chatTableView.contentOffset.y + diff);
        }
    }
    
    [self changeInputBarBottomLayoutGuideConstant:heightFromBottom];
}

#pragma mark - MCRecorderViewDelegate
- (void)recordEnd {
    [self finishRecord:CGPointZero];
}

- (void)recordStarted {
    [self beginRecord:CGPointZero];
}

- (void)recordCanceld {
    [self cancelRecord:CGPointZero];
}

#pragma mark - emoji delegate and datasource

- (void)MQInputViewObtainEmojiStr:(NSString *)emojiStr{
    MQGrowingTextView *textField = [(MQTabInputContentView *)self.bottomBar.contentView textField];
    [textField insertTextAtCursor:emojiStr];
    [self updateToolbarSendButtonState];
}
- (void)MQInputViewDeleteEmoji{
    MQGrowingTextView *textField = [(MQTabInputContentView *)self.bottomBar.contentView textField];
    [textField deleteBackwardAtCursor];
    [self updateToolbarSendButtonState];
}
- (void)MQInputViewSendEmoji{
    MQGrowingTextView *textField = [(MQTabInputContentView *)self.bottomBar.contentView textField];
    NSString *text = textField.text ?: @"";
    if ([text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].length > 0) {
        if ([self handleSendMessageAbility]) {
            BOOL didSend = [self sendTextMessage:text];
            if (didSend) {
                textField.text = @"";
            }
            [self updateToolbarSendButtonState];
        }
    }
}


#pragma mark -

- (void)handlePopRecognizer:(UIScreenEdgePanGestureRecognizer*)recognizer {
    CGPoint translation = [recognizer translationInView:self.view];
    
    CGFloat xPercent = translation.x / CGRectGetWidth(self.view.bounds) * 0.5;
    
    switch (recognizer.state) {
        case UIGestureRecognizerStateBegan:
            [MQTransitioningAnimation setInteractive:YES];
            [self dismissViewControllerAnimated:YES completion:nil];
            break;
        case UIGestureRecognizerStateChanged:
            [MQTransitioningAnimation updateInteractiveTransition:xPercent];
            break;
        default:
            if (xPercent < .25) {
                [MQTransitioningAnimation cancelInteractiveTransition];
            } else {
                [MQTransitioningAnimation finishInteractiveTransition];
            }
            [MQTransitioningAnimation setInteractive:NO];
            break;
    }
}

#endif

#pragma mark - lazy

- (MQEvaluationView *)evaluationView {
    if (!_evaluationView) {
        _evaluationView = [[MQEvaluationView alloc] init];
        _evaluationView.delegate = self;
    }
    return _evaluationView;
}

- (MQTabInputContentView *)contentView {
    if (!_contentView) {
        _contentView = [[MQTabInputContentView alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width, emojikeyboardHeight )];
    }
    return _contentView;
}

- (MQBottomBar *)bottomBar {
    if (!_bottomBar) {
//        MQTabInputContentView *contentView = [[MQTabInputContentView alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width, emojikeyboardHeight )];
        
        _bottomBar = [[MQBottomBar alloc] initWithFrame:CGRectMake(0, 0, self.view.frame.size.width, kMQChatViewInputBarHeight) contentView: self.contentView];
        _bottomBar.delegate = self;
        _bottomBar.contentViewDelegate = self;
//        [contentView setupButtons];
        
    }
    return _bottomBar;
}

- (MQKeyboardController *)keyboardView {
    if (!_keyboardView) {
        _keyboardView = [[MQKeyboardController alloc] initWithResponders:@[self.bottomBar.contentView, self.bottomBar] contextView:self.view panGestureRecognizer:self.chatTableView.panGestureRecognizer delegate:self];
        _keyboardView.keyboardTriggerPoint = CGPointMake(0, self.constaintInputBarHeight.constant);
    }
    return _keyboardView;
}

- (MQRecorderView *)displayRecordView {
    if (!_displayRecordView) {
        _displayRecordView = [[MQRecorderView alloc] initWithFrame: CGRectMake(0, 0, self.view.frame.size.width, 258)];
        _displayRecordView.delegate = self;
        _displayRecordView.backgroundColor = [[UIColor alloc] initWithRed: 242/255.0 green: 242/255.0 blue: 247/255.0 alpha: 1];
    }
    return _displayRecordView;
}

- (MQRecordView *)recordView {
    //如果开发者不自定义录音界面，则将播放界面显示出来
    if (!_recordView) {
        _recordView = [[MQRecordView alloc] initWithFrame:CGRectMake(0,
                                                                     0,
                                                                     self.chatTableView.frame.size.width,
                                                                     /*viewSize.height*/[UIScreen mainScreen].bounds.size.height - self.bottomBar.frame.size.height)
                                        maxRecordDuration:[MQChatViewConfig sharedConfig].maxVoiceDuration];
        _recordView.recordMode = [MQChatViewConfig sharedConfig].recordMode;
        _recordView.keepSessionActive = [MQChatViewConfig sharedConfig].keepAudioSessionActive;
        _recordView.recordViewDelegate = self;
        //        [self.view addSubview:_recordView];
    }
    
    return _recordView;
}

#pragma 美洽留言的界面
- (void)showMQMessageForm {
    MQMessageFormViewManager *formManager = [[MQMessageFormViewManager alloc] init];
    [formManager pushMQMessageFormViewControllerInViewController:self];
}

/**
 显示数据提交遮罩层
 */
- (void)showActivityIndicatorView {
    if (!translucentView) {
        translucentView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.chatTableView.frame.size.width, self.chatTableView.frame.size.height)];
        translucentView.backgroundColor = [UIColor blackColor];
        translucentView.alpha = 0.5;
        translucentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        
        activityIndicatorView = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
        activityIndicatorView.color = [UIColor whiteColor];
        [activityIndicatorView setCenter:CGPointMake(self.chatTableView.frame.size.width / 2.0, self.chatTableView.frame.size.height / 2.0)];
        [translucentView addSubview:activityIndicatorView];
        activityIndicatorView.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleBottomMargin;
        [self.view addSubview:translucentView];
    }
    
    translucentView.hidden = NO;
    translucentView.alpha = 0;
    [activityIndicatorView startAnimating];
    [UIView animateWithDuration:0.5 animations:^{
        self->translucentView.alpha = 0.5;
    }];
}

/**
 隐藏数据提交遮罩层
 */
- (void)dismissActivityIndicatorView {
    if (translucentView) {
        [activityIndicatorView stopAnimating];
        translucentView.hidden = YES;
    }
}


#pragma mark - network status view

/**
 显示网络链接错误的提示
 */
- (void)showNetworkStatusViewWithText:(NSString *)content {
    if (!networkStatusLable) {
        networkStatusLable = [[UILabel alloc] initWithFrame:CGRectZero];
        networkStatusLable.textAlignment = NSTextAlignmentCenter;
        networkStatusLable.backgroundColor = [UIColor redColor];
        [self.view addSubview:networkStatusLable];
        [self.view bringSubviewToFront:networkStatusLable];
        networkStatusLable.translatesAutoresizingMaskIntoConstraints = NO;
        [self.view addConstraints:@[
        [NSLayoutConstraint constraintWithItem:networkStatusLable attribute:NSLayoutAttributeTop relatedBy:NSLayoutRelationEqual toItem:self.view attribute:NSLayoutAttributeTop multiplier:1 constant:[MQChatDeviceUtil getDeviceNavRect:self].size.height + [MQChatDeviceUtil getDeviceStatusBarRect].size.height],
        [NSLayoutConstraint constraintWithItem:networkStatusLable attribute:NSLayoutAttributeLeft relatedBy:NSLayoutRelationEqual toItem:self.view attribute:NSLayoutAttributeLeft multiplier:1 constant:0],
        [NSLayoutConstraint constraintWithItem:networkStatusLable attribute:NSLayoutAttributeRight relatedBy:NSLayoutRelationEqual toItem:self.view attribute:NSLayoutAttributeRight multiplier:1 constant:0],
        [NSLayoutConstraint constraintWithItem:networkStatusLable attribute:NSLayoutAttributeHeight relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:1 constant:30],
        ]];
    }
    
    UIImage *iconImage = [content isEqualToString:[MQBundleUtil localizedStringForKey:@"network_connect_error"]] ? [MQAssetUtil networkStatusError] : [MQAssetUtil networkStatusWarning];
    UIColor *statusBackgroundColor = [content isEqualToString:[MQBundleUtil localizedStringForKey:@"network_connect_error"]] ? [UIColor mq_colorWithHexString:@"#FFECEA"] : [UIColor mq_colorWithHexString:@"#FFF5E6"];
    
    NSMutableAttributedString * mutableAttr = [[NSMutableAttributedString alloc] init];
    NSTextAttachment *attachment = [[NSTextAttachment alloc] init];
    attachment.image = iconImage;
    attachment.bounds = CGRectMake(0, -2, 15, 15);
    [mutableAttr appendAttributedString:[NSAttributedString attributedStringWithAttachment:attachment]];
    
    [mutableAttr appendAttributedString:[
                                         [NSMutableAttributedString alloc] initWithString:[NSString stringWithFormat:@" %@",content] attributes:@{NSFontAttributeName :[UIFont systemFontOfSize:14.0],
                                                                                                                        NSForegroundColorAttributeName : [UIColor grayColor],}]];
    
    networkStatusLable.attributedText = mutableAttr;
    networkStatusLable.hidden = NO;
    networkStatusLable.backgroundColor = statusBackgroundColor;
}

/**
 隐藏网络链接错误的提示
 */
- (void)dismissNetworkStatusView {
    if (networkStatusLable) {
        networkStatusLable.hidden = YES;
    }
}

@end
