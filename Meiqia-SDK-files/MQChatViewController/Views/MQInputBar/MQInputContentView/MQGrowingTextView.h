//
//  MQGrowingTextView.h
//  MeiQiaSDK
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class MQGrowingTextView;

@protocol MQGrowingTextViewDelegate <NSObject>

@optional
- (BOOL)growingTextViewShouldBeginEditing:(MQGrowingTextView *)growingTextView;
- (BOOL)growingTextViewShouldEndEditing:(MQGrowingTextView *)growingTextView;

- (void)growingTextViewDidBeginEditing:(MQGrowingTextView *)growingTextView;
- (void)growingTextViewDidEndEditing:(MQGrowingTextView *)growingTextView;

- (BOOL)growingTextView:(MQGrowingTextView *)growingTextView
shouldChangeTextInRange:(NSRange)range
        replacementText:(NSString *)text;
- (void)growingTextViewDidChange:(MQGrowingTextView *)growingTextView;

- (void)growingTextView:(MQGrowingTextView *)growingTextView willChangeHeight:(CGFloat)height;
- (void)growingTextView:(MQGrowingTextView *)growingTextView didChangeHeight:(CGFloat)height;

- (void)growingTextViewDidChangeSelection:(MQGrowingTextView *)growingTextView;
- (BOOL)growingTextViewShouldReturn:(MQGrowingTextView *)growingTextView;

@end

@interface MQGrowingTextView : UIView <UITextViewDelegate>

@property (nonatomic, strong, readonly) UITextView *internalTextView;
@property (nonatomic, weak, nullable) id<MQGrowingTextViewDelegate> delegate;

@property (nonatomic, assign) NSInteger maxNumberOfLines;
@property (nonatomic, assign) NSInteger minNumberOfLines;
@property (nonatomic, assign) CGFloat maxHeight;
@property (nonatomic, assign) CGFloat minHeight;
@property (nonatomic, assign) BOOL animateHeightChange;
@property (nonatomic, assign) NSTimeInterval animationDuration;

@property (nonatomic, copy, nullable) NSString *placeholder;
@property (nonatomic, strong, nullable) UIColor *placeholderColor;

@property (nonatomic, copy, null_resettable) NSString *text;
@property (nonatomic, strong, nullable) UIFont *font;
@property (nonatomic, strong, nullable) UIColor *textColor;
@property (nonatomic, assign) NSTextAlignment textAlignment;
@property (nonatomic, assign) NSRange selectedRange;
@property (nonatomic, strong, nullable) UIView *inputView;
@property (nonatomic, strong, nullable) UIView *inputAccessoryView;
@property (nonatomic, assign, getter=isEditable) BOOL editable;
@property (nonatomic, assign) UIDataDetectorTypes dataDetectorTypes;
@property (nonatomic, assign) UIReturnKeyType returnKeyType;
@property (nonatomic, assign) UIKeyboardType keyboardType;
@property (nonatomic, assign) UIEdgeInsets contentInset;
@property (nonatomic, assign) BOOL isScrollable;
@property (nonatomic, assign) BOOL enablesReturnKeyAutomatically;

- (instancetype)initWithFrame:(CGRect)frame textContainer:(nullable NSTextContainer *)textContainer;

- (BOOL)hasText;
- (void)scrollRangeToVisible:(NSRange)range;
- (void)refreshHeight;
- (void)setTextViewRadius:(CGFloat)cornerRadius;
- (void)reloadInputViews;
- (void)insertTextAtCursor:(NSString *)text;
- (void)deleteBackwardAtCursor;

@end

NS_ASSUME_NONNULL_END
