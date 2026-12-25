//
//  MQRefresh.m
//  Meiqia-SDK-Demo
//
//  Created by ian luo on 2017/2/20.
//  Copyright © 2017年 Meiqia. All rights reserved.
//

#import "MQRefresh.h"
#import "MQChatViewConfig.h"
#import <objc/runtime.h>

static CGFloat const kMQRefreshHeaderHeight = 44.0;
static const void *kMQChatTableViewRefreshViewKey = &kMQChatTableViewRefreshViewKey;
static const void *kMQChatTableViewRefreshActionKey = &kMQChatTableViewRefreshActionKey;

#pragma mark - MQChatTableView (MQRefresh)

@implementation MQChatTableView (MQRefresh)

- (void(^)(void))mq_refreshAction {
    return (void(^)(void))objc_getAssociatedObject(self, kMQChatTableViewRefreshActionKey);
}

- (void)setMq_refreshAction:(void(^)(void))action {
    objc_setAssociatedObject(self, kMQChatTableViewRefreshActionKey, action, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (MQRefresh *)refreshView {
    return (MQRefresh *)objc_getAssociatedObject(self, kMQChatTableViewRefreshViewKey);
}

- (void)setRefreshView:(MQRefresh *)refreshView {
    objc_setAssociatedObject(self, kMQChatTableViewRefreshViewKey, refreshView, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)setupPullRefreshWithAction:(void(^)(void))action {
    self.mq_refreshAction = action;

    if (self.refreshControl) {
        [self.refreshControl removeTarget:self action:@selector(mq_handlePullRefresh:) forControlEvents:UIControlEventValueChanged];
    }

    CGFloat initialWidth = self.bounds.size.width > 0 ? self.bounds.size.width : CGRectGetWidth(UIScreen.mainScreen.bounds);
    self.refreshView = [[MQRefresh alloc] initWithFrame:CGRectMake(0, 0, initialWidth, kMQRefreshHeaderHeight)];
    self.refreshView.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    if (self.tableHeaderView && [self.tableHeaderView isKindOfClass:[MQRefresh class]]) {
        self.tableHeaderView = nil;
    }

    UIRefreshControl *refreshControl = [[UIRefreshControl alloc] init];
    UIColor *tintColor = [MQChatViewConfig sharedConfig].chatViewStyle.pullRefreshColor;
    if (tintColor) {
        refreshControl.tintColor = tintColor;
    }
    [refreshControl addTarget:self action:@selector(mq_handlePullRefresh:) forControlEvents:UIControlEventValueChanged];
    self.refreshControl = refreshControl;
}

- (void)mq_handlePullRefresh:(UIRefreshControl *)sender {
    if (self.refreshView.status == MQRefreshStatusEnd) {
        [sender endRefreshing];
        return;
    }
    if (self.refreshView.status == MQRefreshStatusLoading) {
        return;
    }
    [self.refreshView setIsLoading:YES];
    void (^action)(void) = self.mq_refreshAction;
    if (action) {
        action();
    }
}

- (void)startAnimation {
    if (self.refreshView.status == MQRefreshStatusEnd || self.refreshView.status == MQRefreshStatusLoading) {
        return;
    }
    [self.refreshView setIsLoading:YES];
    if (self.refreshControl && !self.refreshControl.isRefreshing) {
        [self.refreshControl beginRefreshing];
    }
    void (^action)(void) = self.mq_refreshAction;
    if (action) {
        action();
    }
}

- (void)stopAnimationCompletion:(void(^)(void))action {
    if (self.refreshControl.isRefreshing) {
        [self.refreshControl endRefreshing];
    }
    if (self.refreshView.status == MQRefreshStatusLoading) {
        [self.refreshView setIsLoading:NO];
    }
    if (action) {
        action();
    }
}

- (void)setLoadEnded {
    if (self.refreshControl) {
        if (self.refreshControl.isRefreshing) {
            [self.refreshControl endRefreshing];
        }
        [self.refreshControl removeTarget:self action:@selector(mq_handlePullRefresh:) forControlEvents:UIControlEventValueChanged];
        self.refreshControl = nil;
    }

    [self.refreshView setLoadEnd];

    CGFloat headerWidth = self.bounds.size.width > 0 ? self.bounds.size.width : CGRectGetWidth(UIScreen.mainScreen.bounds);
    self.refreshView.frame = CGRectMake(0, 0, headerWidth, kMQRefreshHeaderHeight);
    if (self.tableHeaderView != self.refreshView) {
        self.tableHeaderView = self.refreshView;
    }
}

@end

#pragma mark - MQRefresh

@interface MQRefresh()

@property (nonatomic, assign, readwrite) MQRefreshStatus status;
@property (nonatomic, strong) NSMutableDictionary *textMap;
@property (nonatomic, strong) NSMutableDictionary *viewMap;
@property (nonatomic, strong) UILabel *textLabel;
@property (nonatomic, strong) UIView *customViewContainer;

@end

@implementation MQRefresh

- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:CGRectMake(0, 0, frame.size.width, frame.size.height > 0 ? frame.size.height : kMQRefreshHeaderHeight)]) {
        [self setup];
    }
    return self;
}

- (void)setup {
    self.backgroundColor = [UIColor clearColor];
    self.textMap = [@{
        @(MQRefreshStatusNormal) : @"下拉加载历史消息",
        @(MQRefreshStatusDraging) : @"Pull down",
        @(MQRefreshStatusTriggered) : @"Release to load",
        @(MQRefreshStatusLoading) : @"Loading...",
        @(MQRefreshStatusEnd) : @"No more data",
    } mutableCopy];
    self.viewMap = [NSMutableDictionary new];
    [self setupUI];
}

- (void)setupUI {
    self.customViewContainer = [[UIView alloc] initWithFrame:self.bounds];
    self.customViewContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.customViewContainer.hidden = YES;

    self.textLabel = [[UILabel alloc] initWithFrame:self.bounds];
    self.textLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.textLabel.textAlignment = NSTextAlignmentCenter;
    self.textLabel.textColor = [UIColor grayColor];
    self.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];

    [self addSubview:self.customViewContainer];
    [self addSubview:self.textLabel];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.textLabel.frame = self.bounds;
    self.customViewContainer.frame = self.bounds;
    for (UIView *subview in self.customViewContainer.subviews) {
        subview.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
    }
}

- (void)updateStatusWithTopOffset:(CGFloat)topOffset {
    if (topOffset > 0) { return; }
    if (self.status == MQRefreshStatusLoading || self.status == MQRefreshStatusEnd) { return; }

    if (topOffset == 0) {
        [self updateForStatus:MQRefreshStatusNormal];
    } else if (topOffset < -self.bounds.size.height) {
        [self updateForStatus:MQRefreshStatusTriggered];
    } else if (topOffset < 0) {
        [self updateForStatus:MQRefreshStatusDraging];
    }
}

- (void)setIsLoading:(BOOL)isLoading {
    [self updateForStatus:isLoading ? MQRefreshStatusLoading : MQRefreshStatusNormal];
}

- (void)setLoadEnd {
    [self updateForStatus:MQRefreshStatusEnd];
}

- (void)updateForStatus:(MQRefreshStatus)status {
    self.status = status;
    if (![self updateCustomViewForStatus:status]) {
        [self updateTextForStatus:status];
    }
}

- (void)updateTextForStatus:(MQRefreshStatus)status {
    self.textLabel.text = self.textMap[@(status)];
}

- (BOOL)updateCustomViewForStatus:(MQRefreshStatus)status {
    [self.customViewContainer.subviews enumerateObjectsUsingBlock:^(__kindof UIView * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
        [obj removeFromSuperview];
    }];

    UIView *customView = self.viewMap[@(status)];
    if (customView != nil) {
        [self.customViewContainer addSubview:customView];
        customView.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
        self.textLabel.hidden = YES;
        self.customViewContainer.hidden = NO;
        return YES;
    } else {
        self.textLabel.hidden = NO;
        self.customViewContainer.hidden = YES;
        return NO;
    }
}

- (void)setText:(NSString *)text forStatus:(MQRefreshStatus)status {
    if (text.length > 0) {
        self.textMap[@(status)] = text;
        if (self.status == status) {
            [self updateTextForStatus:status];
        }
    }
}

- (void)setView:(UIView *)view forStatus:(MQRefreshStatus)status {
    NSParameterAssert([view isKindOfClass:UIView.class]);
    self.viewMap[@(status)] = view;
    if (self.status == status) {
        [self updateCustomViewForStatus:status];
    }
}

@end
