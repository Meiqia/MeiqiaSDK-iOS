//
//  MQEvaluationView.m
//  MQChatViewControllerDemo
//
//  Created by ijinmao on 16/1/19.
//  Copyright © 2016年 ijinmao. All rights reserved.
//

#import "MQEvaluationView.h"
#import <QuartzCore/QuartzCore.h>
#import "MQChatDeviceUtil.h"
#import "MQEvaluationCell.h"
#import "MQChatViewConfig.h"
#import "UIColor+MQHex.h"
#import "MQServiceToViewInterface.h"
#import "MQBundleUtil.h"
#import "MQWindowUtil.h"

static CGFloat const kMQEvaluationTopPadding = 20.0;
static CGFloat const kMQEvaluationBottomPadding = 18.0;
static CGFloat const kMQEvaluationHorizontalSpacing = 20.0;
static CGFloat const kMQEvaluationTitleBottomSpacing = 14.0;
static CGFloat const kMQEvaluationTableBottomSpacing = 12.0;
static CGFloat const kMQEvaluationAlertButtonHeight = 48.0;
static CGFloat const kMQEvaluationAlertCornerRadius = 14.0;
static NSInteger const kMQEvaluationTitleMaxLines = 3;

#pragma mark - Native Evaluation Modal Alert View

@interface MQEvaluationModalView : UIView <UIGestureRecognizerDelegate>

@property (nonatomic, strong) UIView *containerView;
@property (nonatomic, copy) NSArray<NSString *> *buttonTitles;
@property (nonatomic, copy) void (^onButtonTapped)(NSInteger buttonIndex);

- (BOOL)didShowAlertView;
- (void)show;
- (void)close;
- (void)updateDialogLayoutAnimated:(BOOL)animated;

@end

@implementation MQEvaluationModalView {
    UIView *_dialogView;
    UIView *_cardView;
    UIView *_buttonTopLine;
    UIView *_buttonVerticalLine;
    NSMutableArray<UIButton *> *_actionButtons;
    CGFloat _keyboardHeight;
    BOOL _isShowing;
}

- (instancetype)init {
    self = [super initWithFrame:[UIScreen mainScreen].bounds];
    if (self) {
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _actionButtons = [NSMutableArray array];

        UITapGestureRecognizer *tapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBackgroundTap:)];
        tapGesture.cancelsTouchesInView = NO;
        tapGesture.delegate = self;
        [self addGestureRecognizer:tapGesture];

        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleKeyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleKeyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleOrientationDidChange:) name:UIDeviceOrientationDidChangeNotification object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (BOOL)didShowAlertView {
    return _isShowing && self.superview != nil;
}

- (CGFloat)hairlineThickness {
    CGFloat scale = [UIScreen mainScreen].scale;
    return scale > 0 ? (1.0 / scale) : 0.5;
}

- (CGSize)dialogSize {
    CGFloat width = self.containerView ? self.containerView.frame.size.width : 310.0;
    CGFloat contentHeight = self.containerView ? self.containerView.frame.size.height : 180.0;
    CGFloat extra = (self.buttonTitles.count > 0) ? (kMQEvaluationAlertButtonHeight + [self hairlineThickness]) : 0.0;
    return CGSizeMake(width, contentHeight + extra);
}

- (CGRect)targetDialogFrame {
    CGSize screenSize = [UIScreen mainScreen].bounds.size;
    CGSize dSize = [self dialogSize];
    CGFloat safeTop = 32.0;
    if (self.window) {
        safeTop = MAX(24.0, self.window.safeAreaInsets.top + 12.0);
    }
    CGFloat availableHeight = screenSize.height - _keyboardHeight;
    CGFloat originY = MAX(safeTop, (availableHeight - dSize.height) / 2.0);
    CGFloat originX = (screenSize.width - dSize.width) / 2.0;
    return CGRectMake(originX, originY, dSize.width, dSize.height);
}

+ (UIImage *)solidColorImage:(UIColor *)color {
    CGRect rect = CGRectMake(0, 0, 1, 1);
    UIGraphicsBeginImageContextWithOptions(rect.size, NO, 0);
    [color setFill];
    UIRectFill(rect);
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

- (UIView *)buildDialogView {
    CGSize screenSize = [UIScreen mainScreen].bounds.size;
    self.frame = CGRectMake(0, 0, screenSize.width, screenSize.height);

    CGRect dFrame = [self targetDialogFrame];
    UIView *dialogContainer = [[UIView alloc] initWithFrame:dFrame];
    dialogContainer.backgroundColor = [UIColor clearColor];
    dialogContainer.layer.shadowColor = [UIColor blackColor].CGColor;
    dialogContainer.layer.shadowOpacity = 0.16f;
    dialogContainer.layer.shadowRadius = 22.0f;
    dialogContainer.layer.shadowOffset = CGSizeMake(0, 8.0f);
    dialogContainer.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:dialogContainer.bounds cornerRadius:kMQEvaluationAlertCornerRadius].CGPath;

    _cardView = [[UIView alloc] initWithFrame:dialogContainer.bounds];
    _cardView.backgroundColor = [UIColor whiteColor];
    _cardView.layer.cornerRadius = kMQEvaluationAlertCornerRadius;
    _cardView.clipsToBounds = YES;
    [dialogContainer addSubview:_cardView];

    if (self.containerView) {
        [_cardView addSubview:self.containerView];
    }

    [_actionButtons removeAllObjects];
    _buttonTopLine = nil;
    _buttonVerticalLine = nil;

    if (self.buttonTitles.count > 0) {
        CGFloat hairline = [self hairlineThickness];
        UIColor *dividerColor = [UIColor colorWithRed:229.0/255.0 green:230.0/255.0 blue:235.0/255.0 alpha:1.0f];
        UIImage *highlightBg = [MQEvaluationModalView solidColorImage:[UIColor colorWithRed:242.0/255.0 green:243.0/255.0 blue:245.0/255.0 alpha:1.0f]];
        UIColor *primaryColor = self.tintColor ?: [UIColor colorWithRed:62.0/255.0 green:139.0/255.0 blue:255.0/255.0 alpha:1.0f];
        UIColor *cancelColor = [UIColor colorWithRed:102.0/255.0 green:102.0/255.0 blue:102.0/255.0 alpha:1.0f];

        _buttonTopLine = [[UIView alloc] init];
        _buttonTopLine.backgroundColor = dividerColor;
        [_cardView addSubview:_buttonTopLine];

        for (NSUInteger i = 0; i < self.buttonTitles.count; i++) {
            BOOL isPrimary = (i + 1 == self.buttonTitles.count && self.buttonTitles.count > 1);
            UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
            btn.tag = (NSInteger)i;
            [btn addTarget:self action:@selector(buttonTapped:) forControlEvents:UIControlEventTouchUpInside];
            [btn setTitle:self.buttonTitles[i] forState:UIControlStateNormal];
            [btn setBackgroundImage:highlightBg forState:UIControlStateHighlighted];

            if (isPrimary) {
                [btn setTitleColor:primaryColor forState:UIControlStateNormal];
                btn.titleLabel.font = [UIFont systemFontOfSize:16.0f weight:UIFontWeightSemibold];
            } else {
                [btn setTitleColor:cancelColor forState:UIControlStateNormal];
                btn.titleLabel.font = [UIFont systemFontOfSize:16.0f weight:UIFontWeightRegular];
            }

            [_cardView addSubview:btn];
            [_actionButtons addObject:btn];
        }

        if (self.buttonTitles.count == 2) {
            _buttonVerticalLine = [[UIView alloc] init];
            _buttonVerticalLine.backgroundColor = dividerColor;
            [_cardView addSubview:_buttonVerticalLine];
        }

        [self layoutButtonsInCardWithSize:dialogContainer.bounds.size hairline:hairline];
    }

    return dialogContainer;
}

- (void)layoutButtonsInCardWithSize:(CGSize)cardSize hairline:(CGFloat)hairline {
    if (_actionButtons.count == 0) {
        return;
    }
    CGFloat buttonTopY = cardSize.height - kMQEvaluationAlertButtonHeight;
    _buttonTopLine.frame = CGRectMake(0, buttonTopY - hairline, cardSize.width, hairline);

    CGFloat buttonWidth = cardSize.width / _actionButtons.count;
    for (NSUInteger i = 0; i < _actionButtons.count; i++) {
        UIButton *btn = _actionButtons[i];
        btn.frame = CGRectMake(i * buttonWidth, buttonTopY, buttonWidth, kMQEvaluationAlertButtonHeight);
    }
    if (_buttonVerticalLine && _actionButtons.count == 2) {
        _buttonVerticalLine.frame = CGRectMake(buttonWidth, buttonTopY, hairline, kMQEvaluationAlertButtonHeight);
    }
}

- (void)updateDialogLayoutAnimated:(BOOL)animated {
    if (!_isShowing || !_dialogView) {
        return;
    }
    CGSize screenSize = [UIScreen mainScreen].bounds.size;
    CGRect targetFrame = [self targetDialogFrame];
    CGFloat hairline = [self hairlineThickness];

    void (^applyLayout)(void) = ^{
        self.frame = CGRectMake(0, 0, screenSize.width, screenSize.height);
        self->_dialogView.frame = targetFrame;
        self->_dialogView.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self->_dialogView.bounds cornerRadius:kMQEvaluationAlertCornerRadius].CGPath;
        self->_cardView.frame = self->_dialogView.bounds;
        [self layoutButtonsInCardWithSize:self->_cardView.bounds.size hairline:hairline];
    };

    if (animated) {
        [UIView animateWithDuration:0.22f delay:0.0 options:UIViewAnimationOptionCurveEaseOut animations:applyLayout completion:nil];
    } else {
        applyLayout();
    }
}

- (void)show {
    UIWindow *window = [MQWindowUtil currentWindow];
    if (!window) {
        return;
    }
    for (UIView *sub in self.subviews) {
        [sub removeFromSuperview];
    }
    _keyboardHeight = 0.0;
    [window addSubview:self];
    _dialogView = [self buildDialogView];
    self.backgroundColor = [UIColor colorWithWhite:0 alpha:0];
    [self addSubview:_dialogView];
    _isShowing = YES;

    _dialogView.layer.opacity = 0.0f;
    _dialogView.layer.transform = CATransform3DMakeScale(1.08f, 1.08f, 1.0f);

    [UIView animateWithDuration:0.22f delay:0.0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.45f];
        self->_dialogView.layer.opacity = 1.0f;
        self->_dialogView.layer.transform = CATransform3DIdentity;
    } completion:nil];
}

- (void)close {
    if (!_isShowing) {
        return;
    }
    _isShowing = NO;
    CATransform3D currentTransform = _dialogView.layer.transform;
    [UIView animateWithDuration:0.18f delay:0.0 options:UIViewAnimationOptionCurveEaseIn animations:^{
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.0f];
        self->_dialogView.layer.transform = CATransform3DConcat(currentTransform, CATransform3DMakeScale(0.94f, 0.94f, 1.0f));
        self->_dialogView.layer.opacity = 0.0f;
    } completion:^(BOOL finished) {
        for (UIView *v in self.subviews) {
            [v removeFromSuperview];
        }
        [self removeFromSuperview];
    }];
}

- (void)buttonTapped:(UIButton *)sender {
    if (self.onButtonTapped) {
        self.onButtonTapped(sender.tag);
    }
}

- (void)handleBackgroundTap:(UITapGestureRecognizer *)gesture {
    [self endEditing:YES];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    if ([touch.view isKindOfClass:[UIControl class]]) {
        return NO;
    }
    return YES;
}

- (void)handleKeyboardWillShow:(NSNotification *)notification {
    CGRect kbRect = [notification.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    _keyboardHeight = kbRect.size.height;
    [self updateDialogLayoutAnimated:YES];
}

- (void)handleKeyboardWillHide:(NSNotification *)notification {
    _keyboardHeight = 0.0;
    [self updateDialogLayoutAnimated:YES];
}

- (void)handleOrientationDidChange:(NSNotification *)notification {
    [self updateDialogLayoutAnimated:YES];
}

@end

#pragma mark - MQEvaluationView

@interface MQEvaluationView()<UITableViewDelegate, UITableViewDataSource, UITextFieldDelegate>

@end

@implementation MQEvaluationView {
    MQEvaluationModalView *evaluationAlertView;
    UIView *customAlertContentView;
    UILabel *alertViewTitleLabel;
    UITableView *evaluationTableView;
    UITextField *commentTextField;
    NSString *currentTitleText;
    UIColor *accentColor;
    NSInteger selectedLevelRow;
}

+ (BOOL)isUsableAccentColor:(UIColor *)color {
    if (!color) {
        return NO;
    }
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat white = 0;
        if ([color getWhite:&white alpha:&a]) {
            r = g = b = white;
        } else {
            return YES;
        }
    }
    if (a < 0.25) {
        return NO;
    }
    CGFloat luminance = 0.299 * r + 0.587 * g + 0.114 * b;
    return luminance < 0.85;
}

+ (UIColor *)resolvedAccentColor {
    MQChatViewConfig *config = [MQChatViewConfig sharedConfig];
    NSArray<UIColor *> *candidates = @[
        config.navBarTintColor ?: [UIColor clearColor],
        config.navBarColor ?: [UIColor clearColor],
        config.chatViewStyle.btnTextColor ?: [UIColor clearColor],
    ];
    for (UIColor *candidate in candidates) {
        if ([self isUsableAccentColor:candidate]) {
            return candidate;
        }
    }
    return [UIColor colorWithRed:62.0/255.0 green:139.0/255.0 blue:255.0/255.0 alpha:1.0];
}

- (instancetype)init {
    self = [super init];
    if (self) {
        selectedLevelRow = 0;
        accentColor = [MQEvaluationView resolvedAccentColor];
        [self initCustomAlertView];
        evaluationAlertView.tintColor = accentColor;
    }
    return self;
}

- (void)initCustomAlertView {
    evaluationAlertView = [[MQEvaluationModalView alloc] init];
    evaluationAlertView.containerView = [self buildCustomAlertContentView];
    evaluationAlertView.buttonTitles = @[
        [MQBundleUtil localizedStringForKey:@"alert_view_cancel"],
        [MQBundleUtil localizedStringForKey:@"alert_view_send"],
    ];
    __weak typeof(self) weakSelf = self;
    evaluationAlertView.onButtonTapped = ^(NSInteger buttonIndex) {
        [weakSelf didTapAlertButtonAtIndex:buttonIndex];
    };
    [self refreshPromptTitleFromEnterpriseConfig];
}

- (CGFloat)preferredDialogWidth {
    CGRect deviceFrame = [MQChatDeviceUtil getDeviceScreenRect];
    CGFloat shortSide = MIN(deviceFrame.size.width, deviceFrame.size.height);
    return MIN(MAX(270.0, shortSide - 60.0), 312.0);
}

- (void)applyTitleText:(NSString *)text {
    NSString *trimmed = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *finalText = trimmed.length > 0 ? trimmed : [MQBundleUtil localizedStringForKey:@"mq_evaluation_title"];
    if ([currentTitleText isEqualToString:finalText] && alertViewTitleLabel.text.length > 0) {
        return;
    }
    currentTitleText = [finalText copy];
    alertViewTitleLabel.text = currentTitleText;
}

- (UIView *)buildCustomAlertContentView {
    CGFloat dialogWidth = [self preferredDialogWidth];
    customAlertContentView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, dialogWidth, 250.0)];
    customAlertContentView.backgroundColor = [UIColor clearColor];

    // 顶部标题：适中字号（16.5pt Semibold），最多显示 3 行，超长尾部省略号截断
    alertViewTitleLabel = [[UILabel alloc] init];
    alertViewTitleLabel.font = [UIFont systemFontOfSize:16.5 weight:UIFontWeightSemibold];
    alertViewTitleLabel.textColor = [UIColor colorWithRed:29.0/255.0 green:33.0/255.0 blue:41.0/255.0 alpha:1.0];
    alertViewTitleLabel.numberOfLines = kMQEvaluationTitleMaxLines;
    alertViewTitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    alertViewTitleLabel.adjustsFontSizeToFitWidth = NO;
    alertViewTitleLabel.textAlignment = NSTextAlignmentCenter;
    [self applyTitleText:[MQBundleUtil localizedStringForKey:@"mq_evaluation_title"]];
    [customAlertContentView addSubview:alertViewTitleLabel];

    // 评价等级列表
    evaluationTableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    evaluationTableView.backgroundColor = [UIColor clearColor];
    evaluationTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    evaluationTableView.scrollEnabled = NO;
    evaluationTableView.delegate = self;
    evaluationTableView.dataSource = self;
    if (@available(iOS 15.0, *)) {
        evaluationTableView.sectionHeaderTopPadding = 0.0;
    }
    [customAlertContentView addSubview:evaluationTableView];

    // 评价内容输入框
    commentTextField = [[UITextField alloc] init];
    NSString *placeholderText = [MQBundleUtil localizedStringForKey:@"mq_evaluation_content"] ?: @"";
    commentTextField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:placeholderText attributes:@{
        NSForegroundColorAttributeName: [UIColor colorWithRed:134.0/255.0 green:144.0/255.0 blue:156.0/255.0 alpha:1.0],
        NSFontAttributeName: [UIFont systemFontOfSize:14.0],
    }];
    commentTextField.delegate = self;
    commentTextField.returnKeyType = UIReturnKeyDone;
    commentTextField.clearButtonMode = UITextFieldViewModeWhileEditing;
    commentTextField.font = [UIFont systemFontOfSize:14.5];
    commentTextField.textColor = [UIColor colorWithRed:29.0/255.0 green:33.0/255.0 blue:41.0/255.0 alpha:1.0];
    commentTextField.backgroundColor = [UIColor colorWithRed:247.0/255.0 green:248.0/255.0 blue:250.0/255.0 alpha:1.0];
    commentTextField.textAlignment = NSTextAlignmentLeft;
    commentTextField.layer.cornerRadius = 8.0;
    commentTextField.layer.borderWidth = 1.0;
    commentTextField.layer.borderColor = [UIColor colorWithRed:229.0/255.0 green:230.0/255.0 blue:235.0/255.0 alpha:1.0].CGColor;
    UIView *paddingView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12.0, 38.0)];
    commentTextField.leftView = paddingView;
    commentTextField.leftViewMode = UITextFieldViewModeAlways;
    [customAlertContentView addSubview:commentTextField];

    [self layoutCustomAlertContent];
    return customAlertContentView;
}

- (void)layoutCustomAlertContent {
    CGFloat dialogWidth = [self preferredDialogWidth];
    CGFloat contentWidth = dialogWidth - kMQEvaluationHorizontalSpacing * 2.0;

    CGFloat maxTitleHeight = ceil(alertViewTitleLabel.font.lineHeight * kMQEvaluationTitleMaxLines) + 2.0;
    CGSize titleFitSize = [alertViewTitleLabel sizeThatFits:CGSizeMake(contentWidth, CGFLOAT_MAX)];
    CGFloat titleHeight = MAX(22.0, MIN(ceil(titleFitSize.height), maxTitleHeight));
    alertViewTitleLabel.frame = CGRectMake(kMQEvaluationHorizontalSpacing, kMQEvaluationTopPadding, contentWidth, titleHeight);

    CGFloat tableY = CGRectGetMaxY(alertViewTitleLabel.frame) + kMQEvaluationTitleBottomSpacing;
    CGFloat tableHeight = [MQEvaluationCell getCellHeight] * 3.0;
    evaluationTableView.frame = CGRectMake(kMQEvaluationHorizontalSpacing, tableY, contentWidth, tableHeight);

    CGFloat commentY = CGRectGetMaxY(evaluationTableView.frame) + kMQEvaluationTableBottomSpacing;
    commentTextField.frame = CGRectMake(kMQEvaluationHorizontalSpacing, commentY, contentWidth, 38.0);

    CGFloat totalHeight = CGRectGetMaxY(commentTextField.frame) + kMQEvaluationBottomPadding;
    customAlertContentView.frame = CGRectMake(0, 0, dialogWidth, totalHeight);
}

- (void)refreshPromptTitleFromEnterpriseConfig {
    __weak typeof(self) weakSelf = self;
    [MQServiceToViewInterface getEnterpriseConfigInfoWithCache:YES complete:^(MQEnterprise *enterprise, NSError *error) {
        NSString *promptText = enterprise.configInfo.evaluationPromtText;
        if (promptText.length == 0) {
            return;
        }
        dispatch_block_t applyBlock = ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            NSString *previousText = strongSelf->currentTitleText;
            [strongSelf applyTitleText:promptText];
            if (![previousText isEqualToString:strongSelf->currentTitleText]) {
                [strongSelf layoutCustomAlertContent];
                [strongSelf->evaluationAlertView updateDialogLayoutAnimated:NO];
            }
        };
        if ([NSThread isMainThread]) {
            applyBlock();
        } else {
            dispatch_async(dispatch_get_main_queue(), applyBlock);
        }
    }];
}

- (void)showEvaluationAlertView {
    if (evaluationAlertView && ![evaluationAlertView didShowAlertView]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            self->accentColor = [MQEvaluationView resolvedAccentColor];
            self->evaluationAlertView.tintColor = self->accentColor;
            [self refreshPromptTitleFromEnterpriseConfig];
            [self layoutCustomAlertContent];
            [self->evaluationTableView reloadData];
            [self->evaluationAlertView show];
        });
    }
}

- (void)didTapAlertButtonAtIndex:(NSInteger)buttonIndex {
    [commentTextField resignFirstResponder];
    if (buttonIndex == 1) {
        if (!self.delegate || ![self.delegate respondsToSelector:@selector(didSelectLevel:comment:)]) {
            commentTextField.text = nil;
            [evaluationAlertView close];
            return;
        }
        NSInteger level = 2;
        NSString *comment = commentTextField.text.length > 0 ? commentTextField.text : @"";
        switch (selectedLevelRow) {
            case 0:
                level = 2;
                break;
            case 1:
                level = 1;
                break;
            case 2:
                level = 0;
                break;
            default:
                break;
        }
        [self.delegate didSelectLevel:level comment:comment];
    }
    commentTextField.text = nil;
    [evaluationAlertView close];
}

#pragma mark - UITextFieldDelegate

- (void)textFieldDidBeginEditing:(UITextField *)textField {
    UIColor *focusColor = accentColor ?: [UIColor colorWithRed:62.0/255.0 green:139.0/255.0 blue:255.0/255.0 alpha:1.0];
    textField.layer.borderColor = [focusColor colorWithAlphaComponent:0.75].CGColor;
    textField.backgroundColor = [UIColor whiteColor];
}

- (void)textFieldDidEndEditing:(UITextField *)textField {
    textField.layer.borderColor = [UIColor colorWithRed:229.0/255.0 green:230.0/255.0 blue:235.0/255.0 alpha:1.0].CGColor;
    textField.backgroundColor = [UIColor colorWithRed:247.0/255.0 green:248.0/255.0 blue:250.0/255.0 alpha:1.0];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [commentTextField resignFirstResponder];
    return NO;
}

#pragma mark - UITableViewDelegate

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return [MQEvaluationCell getCellHeight];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    selectedLevelRow = indexPath.row;
    [tableView reloadData];
}

#pragma mark - UITableViewDataSource

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return 3;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    MQEvaluationCell *cell = [tableView dequeueReusableCellWithIdentifier:@"alertViewTableView"];
    if (!cell) {
        cell = [[MQEvaluationCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"alertViewTableView"];
    }
    [cell setLevel:2 - indexPath.row];
    [cell setOptionSelected:(selectedLevelRow == indexPath.row) accentColor:accentColor];
    if (indexPath.row == 2) {
        [cell hideBottomLine];
    }
    return cell;
}

@end
