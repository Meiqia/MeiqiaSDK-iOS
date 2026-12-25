//
//  MQAttributedLabel.h
//  MeiQiaSDK
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class MQAttributedLabel;

@protocol MQAttributedLabelDelegate <NSObject>

@optional
- (void)attributedLabel:(MQAttributedLabel *)label didSelectLinkWithURL:(NSURL *)url;
- (void)attributedLabel:(MQAttributedLabel *)label didSelectLinkWithPhoneNumber:(NSString *)phoneNumber;
- (void)attributedLabel:(MQAttributedLabel *)label didSelectLinkWithTransitInformation:(NSDictionary *)components;
- (void)attributedLabel:(MQAttributedLabel *)label
didLongPressLinkWithPhoneNumber:(NSString *)phoneNumber
                atPoint:(CGPoint)point;

@end

@interface MQAttributedLabel : UILabel

@property (nonatomic, weak, nullable) id<MQAttributedLabelDelegate> delegate;
@property (nonatomic, assign) NSTextCheckingTypes enabledTextCheckingTypes;
@property (nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *linkAttributes;
@property (nonatomic, copy) NSDictionary<NSAttributedStringKey, id> *activeLinkAttributes;

- (void)addLinkToURL:(nullable NSURL *)url withRange:(NSRange)range;
- (void)addLinkToPhoneNumber:(nullable NSString *)phoneNumber withRange:(NSRange)range;
- (void)addLinkToTransitInformation:(nullable NSDictionary *)components withRange:(NSRange)range;
- (BOOL)containslinkAtPoint:(CGPoint)point;

@end

NS_ASSUME_NONNULL_END
