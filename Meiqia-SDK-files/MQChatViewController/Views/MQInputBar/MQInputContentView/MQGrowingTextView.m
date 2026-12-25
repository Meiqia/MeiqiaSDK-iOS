//
//  MQGrowingTextView.m
//  MeiQiaSDK
//

#import "MQGrowingTextView.h"

@interface MQGrowingTextView () <UIGestureRecognizerDelegate>

@property (nonatomic, strong, readwrite) UITextView *internalTextView;
@property (nonatomic, strong) UILabel *placeholderLabel;
@property (nonatomic, strong, nullable) UIView *storedInputAccessoryView;
@property (nonatomic, strong) UITapGestureRecognizer *switchToKeyboardTapGesture;

@end

@implementation MQGrowingTextView

@synthesize maxNumberOfLines = _maxNumberOfLines;
@synthesize minNumberOfLines = _minNumberOfLines;
@synthesize maxHeight = _maxHeight;
@synthesize minHeight = _minHeight;
@synthesize contentInset = _contentInset;

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self commonInitWithTextContainer:nil];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self commonInitWithTextContainer:nil];
    }
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame textContainer:(NSTextContainer *)textContainer {
    self = [super initWithFrame:frame];
    if (self) {
        [self commonInitWithTextContainer:textContainer];
    }
    return self;
}

- (void)commonInitWithTextContainer:(NSTextContainer *)textContainer {
    CGRect initialBounds = self.bounds;
    _internalTextView = [[UITextView alloc] initWithFrame:initialBounds textContainer:textContainer];
    _internalTextView.delegate = self;
    _internalTextView.scrollEnabled = NO;
    _internalTextView.font = [UIFont systemFontOfSize:15.0];
    _internalTextView.contentInset = UIEdgeInsetsZero;
    _internalTextView.showsHorizontalScrollIndicator = NO;
    _internalTextView.backgroundColor = [UIColor clearColor];
    _internalTextView.text = @"";
    [self addSubview:_internalTextView];

    _switchToKeyboardTapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTapToSwitchSystemKeyboard:)];
    _switchToKeyboardTapGesture.cancelsTouchesInView = NO;
    _switchToKeyboardTapGesture.delaysTouchesBegan = NO;
    _switchToKeyboardTapGesture.delaysTouchesEnded = NO;
    _switchToKeyboardTapGesture.delegate = self;
    [self addGestureRecognizer:_switchToKeyboardTapGesture];

    _placeholderLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _placeholderLabel.userInteractionEnabled = NO;
    _placeholderLabel.numberOfLines = 0;
    _placeholderLabel.backgroundColor = [UIColor clearColor];
    _placeholderLabel.font = _internalTextView.font;
    _placeholderLabel.textColor = [UIColor lightGrayColor];
    [_internalTextView addSubview:_placeholderLabel];

    _animateHeightChange = YES;
    _animationDuration = 0.1;
    _minNumberOfLines = 1;
    _maxNumberOfLines = 3;

    [self recalculateMinHeight];
    [self recalculateMaxHeight];
    [self sizeToFit];
    [self updatePlaceholderVisibility];
}

#pragma mark - Layout & Sizing

- (CGSize)sizeThatFits:(CGSize)size {
    if (self.text.length == 0 && self.minHeight > 0) {
        size.height = self.minHeight;
    }
    return size;
}

- (CGRect)internalTextViewFrameForBounds:(CGRect)bounds {
    CGFloat width = MAX(0.0, bounds.size.width - _contentInset.left - _contentInset.right);
    return CGRectMake(_contentInset.left,
                      _contentInset.top - _contentInset.bottom,
                      width,
                      bounds.size.height);
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGRect targetFrame = [self internalTextViewFrameForBounds:self.bounds];
    if (!CGRectEqualToRect(self.internalTextView.frame, targetFrame)) {
        self.internalTextView.frame = targetFrame;
    }
    [self layoutPlaceholderLabel];
}

- (void)layoutPlaceholderLabel {
    UIEdgeInsets textInset = self.internalTextView.textContainerInset;
    CGFloat linePadding = self.internalTextView.textContainer.lineFragmentPadding;
    CGFloat x = textInset.left + linePadding;
    CGFloat y = textInset.top;
    CGFloat maxWidth = MAX(0.0, self.internalTextView.bounds.size.width - x - textInset.right - linePadding);
    CGFloat maxHeight = MAX(0.0, self.internalTextView.bounds.size.height - y - textInset.bottom);

    if (self.placeholderLabel.text.length == 0 || maxWidth <= 0.0 || maxHeight <= 0.0) {
        self.placeholderLabel.frame = CGRectMake(x, y, maxWidth, 0.0);
        return;
    }

    CGSize fitSize = [self.placeholderLabel sizeThatFits:CGSizeMake(maxWidth, maxHeight)];
    self.placeholderLabel.frame = CGRectMake(x, y, maxWidth, MIN(ceil(fitSize.height), maxHeight));
}

- (void)updatePlaceholderVisibility {
    BOOL hasContent = (self.internalTextView.text.length > 0 || self.internalTextView.markedTextRange != nil);
    self.placeholderLabel.hidden = hasContent || (self.placeholderLabel.text.length == 0);
}

- (CGFloat)effectiveMeasureWidth {
    CGFloat width = self.internalTextView.bounds.size.width;
    if (width <= 0.0) {
        width = self.bounds.size.width - _contentInset.left - _contentInset.right;
    }
    return width > 0.0 ? width : 300.0;
}

- (CGFloat)heightForNumberOfLines:(NSInteger)numberOfLines {
    NSInteger clampedLines = MAX(1, numberOfLines);
    NSMutableString *sample = [NSMutableString stringWithString:@"W"];
    for (NSInteger i = 1; i < clampedLines; i++) {
        [sample appendString:@"\nW"];
    }

    UITextView *scratch = [[UITextView alloc] initWithFrame:CGRectMake(0, 0, [self effectiveMeasureWidth], 0)];
    scratch.font = self.internalTextView.font ?: [UIFont systemFontOfSize:15.0];
    scratch.textContainerInset = self.internalTextView.textContainerInset;
    scratch.textContainer.lineFragmentPadding = self.internalTextView.textContainer.lineFragmentPadding;
    scratch.text = sample;

    return ceil([scratch sizeThatFits:CGSizeMake([self effectiveMeasureWidth], CGFLOAT_MAX)].height);
}

- (void)recalculateMinHeight {
    if (_minNumberOfLines > 0) {
        _minHeight = [self heightForNumberOfLines:_minNumberOfLines];
    }
}

- (void)recalculateMaxHeight {
    if (_maxNumberOfLines > 0) {
        _maxHeight = [self heightForNumberOfLines:_maxNumberOfLines];
    }
}

- (CGFloat)measureHeight {
    return ceil([self.internalTextView sizeThatFits:CGSizeMake([self effectiveMeasureWidth], CGFLOAT_MAX)].height);
}

- (void)refreshHeight {
    [self updatePlaceholderVisibility];

    CGFloat measuredHeight = [self measureHeight];
    CGFloat targetHeight = measuredHeight;

    if (!self.internalTextView.hasText || targetHeight < self.minHeight) {
        targetHeight = self.minHeight;
    } else if (self.maxHeight > 0.0 && targetHeight > self.maxHeight) {
        targetHeight = self.maxHeight;
    }

    BOOL shouldEnableScroll = (self.maxHeight > 0.0 && measuredHeight > self.maxHeight);
    if (shouldEnableScroll) {
        if (!self.internalTextView.scrollEnabled) {
            self.internalTextView.scrollEnabled = YES;
            [self.internalTextView flashScrollIndicators];
        }
    } else {
        if (self.internalTextView.scrollEnabled) {
            self.internalTextView.scrollEnabled = NO;
        }
        if (!CGPointEqualToPoint(self.internalTextView.contentOffset, CGPointZero)) {
            self.internalTextView.contentOffset = CGPointZero;
        }
    }

    if (fabs(self.frame.size.height - targetHeight) > 0.5) {
        if (self.animateHeightChange && self.window != nil) {
            [UIView animateWithDuration:self.animationDuration
                                  delay:0.0
                                options:(UIViewAnimationOptionAllowUserInteraction |
                                         UIViewAnimationOptionBeginFromCurrentState)
                             animations:^{
                                 [self resizeTextViewToHeight:targetHeight];
                             }
                             completion:^(BOOL finished) {
                                 if ([self.delegate respondsToSelector:@selector(growingTextView:didChangeHeight:)]) {
                                     [self.delegate growingTextView:self didChangeHeight:targetHeight];
                                 }
                             }];
        } else {
            [self resizeTextViewToHeight:targetHeight];
            if ([self.delegate respondsToSelector:@selector(growingTextView:didChangeHeight:)]) {
                [self.delegate growingTextView:self didChangeHeight:targetHeight];
            }
        }
    }

    if (self.internalTextView.scrollEnabled && self.internalTextView.selectedRange.location != NSNotFound) {
        [self.internalTextView scrollRangeToVisible:self.internalTextView.selectedRange];
    }

    if ([self.delegate respondsToSelector:@selector(growingTextViewDidChange:)]) {
        [self.delegate growingTextViewDidChange:self];
    }
}

- (void)resizeTextViewToHeight:(CGFloat)newHeight {
    if ([self.delegate respondsToSelector:@selector(growingTextView:willChangeHeight:)]) {
        [self.delegate growingTextView:self willChangeHeight:newHeight];
    }

    CGRect updatedFrame = self.frame;
    updatedFrame.size.height = newHeight;
    self.frame = updatedFrame;

    CGRect internalFrame = [self internalTextViewFrameForBounds:self.bounds];
    if (!CGRectEqualToRect(self.internalTextView.frame, internalFrame)) {
        self.internalTextView.frame = internalFrame;
    }
    [self layoutPlaceholderLabel];
}

- (void)setTextViewRadius:(CGFloat)cornerRadius {
    self.layer.cornerRadius = cornerRadius;
    self.internalTextView.layer.cornerRadius = cornerRadius;
}

#pragma mark - Responder

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self switchToSystemKeyboardIfNeeded];
    if (!self.internalTextView.isFirstResponder) {
        [self.internalTextView becomeFirstResponder];
    }
}

- (void)handleTapToSwitchSystemKeyboard:(UITapGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateEnded) {
        [self switchToSystemKeyboardIfNeeded];
    }
}

- (void)switchToSystemKeyboardIfNeeded {
    if (self.internalTextView.isFirstResponder && self.internalTextView.inputView != nil) {
        self.internalTextView.inputView = nil;
        [self.internalTextView reloadInputViews];
    }
}

#pragma mark - UIGestureRecognizerDelegate

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (gestureRecognizer == self.switchToKeyboardTapGesture) {
        return self.internalTextView.isFirstResponder && self.internalTextView.inputView != nil;
    }
    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    if (gestureRecognizer == self.switchToKeyboardTapGesture) {
        return YES;
    }
    return NO;
}

- (BOOL)becomeFirstResponder {
    [super becomeFirstResponder];
    return [self.internalTextView becomeFirstResponder];
}

- (BOOL)resignFirstResponder {
    [super resignFirstResponder];
    return [self.internalTextView resignFirstResponder];
}

- (BOOL)isFirstResponder {
    return [self.internalTextView isFirstResponder];
}

- (void)reloadInputViews {
    [self.internalTextView reloadInputViews];
}

- (void)insertTextAtCursor:(NSString *)text {
    if (text.length == 0) {
        return;
    }
    if (self.internalTextView.markedTextRange != nil) {
        [self.internalTextView unmarkText];
    }

    NSString *currentText = self.internalTextView.text ?: @"";
    NSRange selectedRange = self.internalTextView.selectedRange;
    if (selectedRange.location == NSNotFound || selectedRange.location > currentText.length) {
        selectedRange = NSMakeRange(currentText.length, 0);
    } else if (selectedRange.location + selectedRange.length > currentText.length) {
        selectedRange.length = currentText.length - selectedRange.location;
    }

    UITextPosition *startPos = [self.internalTextView positionFromPosition:self.internalTextView.beginningOfDocument
                                                                    offset:selectedRange.location];
    UITextPosition *endPos = startPos ? [self.internalTextView positionFromPosition:startPos
                                                                             offset:selectedRange.length] : nil;
    UITextRange *targetTextRange = (startPos && endPos) ? [self.internalTextView textRangeFromPosition:startPos toPosition:endPos] : nil;

    if (targetTextRange) {
        [self.internalTextView replaceRange:targetTextRange withText:text];
    } else {
        BOOL wasScrollEnabled = self.internalTextView.scrollEnabled;
        self.internalTextView.scrollEnabled = YES;
        self.internalTextView.text = [currentText stringByReplacingCharactersInRange:selectedRange withString:text];
        self.internalTextView.scrollEnabled = wasScrollEnabled;
        self.internalTextView.selectedRange = NSMakeRange(selectedRange.location + text.length, 0);
    }

    [self refreshHeight];
    if ([self.delegate respondsToSelector:@selector(growingTextViewDidChangeSelection:)]) {
        [self.delegate growingTextViewDidChangeSelection:self];
    }
}

- (void)deleteBackwardAtCursor {
    if (![self.internalTextView hasText]) {
        return;
    }
    if (self.internalTextView.markedTextRange != nil) {
        [self.internalTextView deleteBackward];
        [self refreshHeight];
        if ([self.delegate respondsToSelector:@selector(growingTextViewDidChangeSelection:)]) {
            [self.delegate growingTextViewDidChangeSelection:self];
        }
        return;
    }

    NSString *currentText = self.internalTextView.text ?: @"";
    NSRange selectedRange = self.internalTextView.selectedRange;
    if (selectedRange.location == NSNotFound || selectedRange.location > currentText.length) {
        selectedRange = NSMakeRange(currentText.length, 0);
    } else if (selectedRange.location + selectedRange.length > currentText.length) {
        selectedRange.length = currentText.length - selectedRange.location;
    }

    NSRange deleteRange = selectedRange;
    if (deleteRange.length == 0) {
        if (deleteRange.location == 0) {
            return;
        }
        __block NSRange lastClusterRange = [currentText rangeOfComposedCharacterSequenceAtIndex:deleteRange.location - 1];
        [currentText enumerateSubstringsInRange:NSMakeRange(0, deleteRange.location)
                                        options:(NSStringEnumerationByComposedCharacterSequences | NSStringEnumerationReverse)
                                     usingBlock:^(NSString * _Nullable substring, NSRange substringRange, NSRange enclosingRange, BOOL * _Nonnull stop) {
            lastClusterRange = substringRange;
            *stop = YES;
        }];
        deleteRange = lastClusterRange;
    }

    UITextPosition *startPos = [self.internalTextView positionFromPosition:self.internalTextView.beginningOfDocument
                                                                    offset:deleteRange.location];
    UITextPosition *endPos = startPos ? [self.internalTextView positionFromPosition:startPos
                                                                             offset:deleteRange.length] : nil;
    UITextRange *targetTextRange = (startPos && endPos) ? [self.internalTextView textRangeFromPosition:startPos toPosition:endPos] : nil;

    if (targetTextRange) {
        [self.internalTextView replaceRange:targetTextRange withText:@""];
    } else {
        BOOL wasScrollEnabled = self.internalTextView.scrollEnabled;
        self.internalTextView.scrollEnabled = YES;
        self.internalTextView.text = [currentText stringByReplacingCharactersInRange:deleteRange withString:@""];
        self.internalTextView.scrollEnabled = wasScrollEnabled;
        self.internalTextView.selectedRange = NSMakeRange(deleteRange.location, 0);
    }

    [self refreshHeight];
    if ([self.delegate respondsToSelector:@selector(growingTextViewDidChangeSelection:)]) {
        [self.delegate growingTextViewDidChangeSelection:self];
    }
}

#pragma mark - Line & Height Properties

- (void)setContentInset:(UIEdgeInsets)contentInset {
    _contentInset = contentInset;
    [self recalculateMinHeight];
    [self recalculateMaxHeight];
    [self setNeedsLayout];
    [self refreshHeight];
}

- (UIEdgeInsets)contentInset {
    return _contentInset;
}

- (void)setMaxNumberOfLines:(NSInteger)maxNumberOfLines {
    if (maxNumberOfLines == 0 && _maxHeight > 0.0) {
        return;
    }
    _maxNumberOfLines = maxNumberOfLines;
    [self recalculateMaxHeight];
    [self sizeToFit];
    [self refreshHeight];
}

- (NSInteger)maxNumberOfLines {
    return _maxNumberOfLines;
}

- (void)setMaxHeight:(CGFloat)maxHeight {
    _maxHeight = maxHeight;
    _maxNumberOfLines = 0;
    [self refreshHeight];
}

- (CGFloat)maxHeight {
    return _maxHeight;
}

- (void)setMinNumberOfLines:(NSInteger)minNumberOfLines {
    if (minNumberOfLines == 0 && _minHeight > 0.0) {
        return;
    }
    _minNumberOfLines = minNumberOfLines;
    [self recalculateMinHeight];
    [self sizeToFit];
    [self refreshHeight];
}

- (NSInteger)minNumberOfLines {
    return _minNumberOfLines;
}

- (void)setMinHeight:(CGFloat)minHeight {
    _minHeight = minHeight;
    _minNumberOfLines = 0;
    [self refreshHeight];
}

- (CGFloat)minHeight {
    return _minHeight;
}

#pragma mark - Placeholder Properties

- (NSString *)placeholder {
    return self.placeholderLabel.text;
}

- (void)setPlaceholder:(NSString *)placeholder {
    self.placeholderLabel.text = placeholder;
    [self layoutPlaceholderLabel];
    [self updatePlaceholderVisibility];
}

- (UIColor *)placeholderColor {
    return self.placeholderLabel.textColor;
}

- (void)setPlaceholderColor:(UIColor *)placeholderColor {
    self.placeholderLabel.textColor = placeholderColor ?: [UIColor lightGrayColor];
}

#pragma mark - Forwarded UITextView Properties

- (void)setText:(NSString *)text {
    BOOL wasScrollEnabled = self.internalTextView.scrollEnabled;
    // Prevent parent scrollView jump when updating UITextView text while scrollEnabled == NO
    self.internalTextView.scrollEnabled = YES;
    self.internalTextView.text = text ?: @"";
    self.internalTextView.scrollEnabled = wasScrollEnabled;

    [self refreshHeight];
    if ([self.delegate respondsToSelector:@selector(growingTextViewDidChangeSelection:)]) {
        [self.delegate growingTextViewDidChangeSelection:self];
    }
}

- (NSString *)text {
    return self.internalTextView.text ?: @"";
}

- (void)setFont:(UIFont *)font {
    UIFont *resolvedFont = font ?: [UIFont systemFontOfSize:15.0];
    self.internalTextView.font = resolvedFont;
    self.placeholderLabel.font = resolvedFont;
    [self recalculateMinHeight];
    [self recalculateMaxHeight];
    [self sizeToFit];
    [self layoutPlaceholderLabel];
    [self refreshHeight];
}

- (UIFont *)font {
    return self.internalTextView.font;
}

- (void)setTextColor:(UIColor *)textColor {
    self.internalTextView.textColor = textColor;
}

- (UIColor *)textColor {
    return self.internalTextView.textColor;
}

- (void)setBackgroundColor:(UIColor *)backgroundColor {
    [super setBackgroundColor:backgroundColor];
    self.internalTextView.backgroundColor = backgroundColor;
}

- (UIColor *)backgroundColor {
    return self.internalTextView.backgroundColor;
}

- (void)setTextAlignment:(NSTextAlignment)textAlignment {
    self.internalTextView.textAlignment = textAlignment;
    self.placeholderLabel.textAlignment = textAlignment;
    [self layoutPlaceholderLabel];
}

- (NSTextAlignment)textAlignment {
    return self.internalTextView.textAlignment;
}

- (void)setSelectedRange:(NSRange)selectedRange {
    self.internalTextView.selectedRange = selectedRange;
}

- (NSRange)selectedRange {
    return self.internalTextView.selectedRange;
}

- (void)setInputView:(UIView *)inputView {
    self.internalTextView.inputView = inputView;
}

- (UIView *)inputView {
    return self.internalTextView.inputView;
}

- (void)setInputAccessoryView:(UIView *)inputAccessoryView {
    self.internalTextView.inputAccessoryView = inputAccessoryView;
    self.storedInputAccessoryView = self.internalTextView.inputAccessoryView;
}

- (UIView *)inputAccessoryView {
    return self.storedInputAccessoryView;
}

- (void)setIsScrollable:(BOOL)isScrollable {
    self.internalTextView.scrollEnabled = isScrollable;
}

- (BOOL)isScrollable {
    return self.internalTextView.scrollEnabled;
}

- (void)setEditable:(BOOL)editable {
    self.internalTextView.editable = editable;
}

- (BOOL)isEditable {
    return self.internalTextView.isEditable;
}

- (void)setReturnKeyType:(UIReturnKeyType)returnKeyType {
    self.internalTextView.returnKeyType = returnKeyType;
}

- (UIReturnKeyType)returnKeyType {
    return self.internalTextView.returnKeyType;
}

- (void)setKeyboardType:(UIKeyboardType)keyboardType {
    self.internalTextView.keyboardType = keyboardType;
}

- (UIKeyboardType)keyboardType {
    return self.internalTextView.keyboardType;
}

- (void)setEnablesReturnKeyAutomatically:(BOOL)enablesReturnKeyAutomatically {
    self.internalTextView.enablesReturnKeyAutomatically = enablesReturnKeyAutomatically;
}

- (BOOL)enablesReturnKeyAutomatically {
    return self.internalTextView.enablesReturnKeyAutomatically;
}

- (void)setDataDetectorTypes:(UIDataDetectorTypes)dataDetectorTypes {
    self.internalTextView.dataDetectorTypes = dataDetectorTypes;
}

- (UIDataDetectorTypes)dataDetectorTypes {
    return self.internalTextView.dataDetectorTypes;
}

- (BOOL)hasText {
    return [self.internalTextView hasText];
}

- (void)scrollRangeToVisible:(NSRange)range {
    [self.internalTextView scrollRangeToVisible:range];
}

#pragma mark - UITextViewDelegate

- (BOOL)textViewShouldBeginEditing:(UITextView *)textView {
    if ([self.delegate respondsToSelector:@selector(growingTextViewShouldBeginEditing:)]) {
        return [self.delegate growingTextViewShouldBeginEditing:self];
    }
    return YES;
}

- (BOOL)textViewShouldEndEditing:(UITextView *)textView {
    if ([self.delegate respondsToSelector:@selector(growingTextViewShouldEndEditing:)]) {
        return [self.delegate growingTextViewShouldEndEditing:self];
    }
    return YES;
}

- (void)textViewDidBeginEditing:(UITextView *)textView {
    if ([self.delegate respondsToSelector:@selector(growingTextViewDidBeginEditing:)]) {
        [self.delegate growingTextViewDidBeginEditing:self];
    }
}

- (void)textViewDidEndEditing:(UITextView *)textView {
    if (textView.inputView != nil) {
        textView.inputView = nil;
    }
    if ([self.delegate respondsToSelector:@selector(growingTextViewDidEndEditing:)]) {
        [self.delegate growingTextViewDidEndEditing:self];
    }
}

- (void)textViewDidChange:(UITextView *)textView {
    [self refreshHeight];
}

- (BOOL)textView:(UITextView *)textView
shouldChangeTextInRange:(NSRange)range
 replacementText:(NSString *)text {
    if (![textView hasText] && [text isEqualToString:@""]) {
        return NO;
    }

    if ([self.delegate respondsToSelector:@selector(growingTextView:shouldChangeTextInRange:replacementText:)]) {
        return [self.delegate growingTextView:self shouldChangeTextInRange:range replacementText:text];
    }

    if ([text isEqualToString:@"\n"] && [self.delegate respondsToSelector:@selector(growingTextViewShouldReturn:)]) {
        BOOL handledReturn = [self.delegate growingTextViewShouldReturn:self];
        return !handledReturn;
    }

    return YES;
}

- (void)textViewDidChangeSelection:(UITextView *)textView {
    if ([self.delegate respondsToSelector:@selector(growingTextViewDidChangeSelection:)]) {
        [self.delegate growingTextViewDidChangeSelection:self];
    }
}

@end
