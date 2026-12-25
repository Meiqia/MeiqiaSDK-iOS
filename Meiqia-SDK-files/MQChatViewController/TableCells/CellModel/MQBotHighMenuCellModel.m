//
//  MQBotHighMenuCellModel.m
//  MQEcoboostSDK-test
//
//  Created by shunxingzhang on 2022/12/28.
//  Copyright © 2022 MeiQia Inc. All rights reserved.
//

#import "MQBotHighMenuCellModel.h"
#import "MQBotHighMenuCell.h"
#import "MQChatViewConfig.h"
#import "MQServiceToViewInterface.h"
#import "MQImageUtil.h"
#import "MQBundleUtil.h"
#import "MQStringSizeUtil.h"
#import "MQAttributedLabel.h"

/**
 *常见问题标题的高度
 */
static CGFloat const kMQBotHighMenuTitleHeight = 30;

@interface MQBotHighMenuCellModel()

/**
 * @brief cell中问题menu的View
 */
@property (nonatomic, readwrite, strong) MQPageView *pageView;
/**
 * @brief cell中消息的id
 */
@property (nonatomic, readwrite, strong) NSString *messageId;

/**
 * @brief 用户名字，暂时没用
 */
@property (nonatomic, readwrite, copy) NSString *userName;

/**
 * @brief cell的高度
 */
@property (nonatomic, readwrite, assign) CGFloat cellHeight;

/**
 * @brief cell的宽度
 */
@property (nonatomic, readwrite, assign) CGFloat cellWidth;

/**
 * @brief 消息的时间
 */
@property (nonatomic, readwrite, copy) NSDate *date;

/**
 * @brief 发送者的头像Path
 */
@property (nonatomic, readwrite, copy) NSString *avatarPath;

/**
 * @brief 发送者的头像的图片
 */
@property (nonatomic, readwrite, copy) UIImage *avatarImage;

/**
 * @brief 聊天气泡的image
 */
@property (nonatomic, readwrite, copy) UIImage *bubbleImage;

/**
 * @brief 消息气泡的frame
 */
@property (nonatomic, readwrite, assign) CGRect bubbleImageFrame;

/**
 * @brief 发送者的头像frame
 */
@property (nonatomic, readwrite, assign) CGRect avatarFrame;

/**
 * @brief 消息的来源类型
 */
@property (nonatomic, readwrite, assign) MQChatCellFromType cellFromType;

/**
 * @brief 「常见问题」label frame
 */
@property (nonatomic, readwrite, assign) CGRect menuTipLabelFrame;

/**
 * @brief 「常见问题」label text
 */
@property (nonatomic, readwrite, copy) NSString *menuTipText;

/**
 * @brief 消息的文字
 */
@property (nonatomic, readwrite, copy) NSAttributedString *cellText;

/**
 * @brief 消息的文字属性
 */
@property (nonatomic, readwrite, copy) NSDictionary *cellTextAttributes;

/**
 * @brief 消息气泡中的文字的frame
 */
@property (nonatomic, readwrite, assign) CGRect textLabelFrame;

/**
 * @brief menu的背景View的frame
 */
@property (nonatomic, readwrite, assign) CGRect menuBackFrame;

/**
 * @brief cell中消息的会话id
 */
@property (nonatomic, readwrite, strong) NSString *conversionId;

@property (nonatomic, strong) MQAttributedLabel *textLabelForHeightCalculation;

@end

@implementation MQBotHighMenuCellModel

- (MQBotHighMenuCellModel *)initCellModelWithMessage:(MQBotHighMenuMessage *)message cellWidth:(CGFloat)cellWidth delegate:(nonnull id<MQCellModelDelegate>)delegate {
    if (self = [super init]) {
        
        self.textLabelForHeightCalculation = [[MQAttributedLabel alloc] initWithFrame:CGRectZero];
        self.textLabelForHeightCalculation.numberOfLines = 0;
        
        self.messageId = message.messageId;
        self.conversionId = message.conversionId;
        self.sendStatus = message.sendStatus;
        
        self.menuTipText = [MQBundleUtil localizedStringForKey:@"bot_menu_problem_tip_text"];
        //文字最大宽度
        CGFloat maxLabelWidth = cellWidth - kMQCellAvatarToHorizontalEdgeSpacing - kMQCellAvatarDiameter - kMQCellAvatarToBubbleSpacing - kMQCellBubbleToTextHorizontalLargerSpacing - kMQCellBubbleToTextHorizontalSmallerSpacing - kMQCellBubbleMaxWidthToEdgeSpacing;
        NSMutableParagraphStyle *contentParagraphStyle = [[NSMutableParagraphStyle alloc] init];
        contentParagraphStyle.lineSpacing = kMQTextCellLineSpacing;
        contentParagraphStyle.lineHeightMultiple = 1.0;
        contentParagraphStyle.lineBreakMode = NSLineBreakByWordWrapping;
        contentParagraphStyle.alignment = NSTextAlignmentLeft;
        NSMutableDictionary *contentAttributes
        = [[NSMutableDictionary alloc]
           initWithDictionary:@{
               NSParagraphStyleAttributeName : contentParagraphStyle,
               NSFontAttributeName : [UIFont systemFontOfSize:kMQCellTextFontSize]
           }];
        if (message.fromType == MQChatMessageOutgoing) {
            contentAttributes[NSForegroundColorAttributeName] = [MQChatViewConfig sharedConfig].outgoingMsgTextColor;
        } else {
            contentAttributes[NSForegroundColorAttributeName] = [MQChatViewConfig sharedConfig].incomingMsgTextColor;
        }
        self.cellTextAttributes = [[NSDictionary alloc] initWithDictionary:contentAttributes];
        if (message.richContent && message.richContent.length > 0) {
            NSString *str = [NSString stringWithFormat:@"<head><style>img{width:%f !important;height:auto}p{font-size:%fpx}ol,ul{padding-left:0;padding-inline-start:0;list-style-position:inside;margin:4px 0}li>p{display:inline;margin:0}</style></head>%@",maxLabelWidth,kMQCellTextFontSize,message.richContent];
                NSAttributedString *attributeString=[[NSAttributedString alloc] initWithData:[str dataUsingEncoding:NSUnicodeStringEncoding] options:@{NSDocumentTypeDocumentAttribute:NSHTMLTextDocumentType} documentAttributes:nil error:nil];
            self.cellText = attributeString;
        } else {
            self.cellText = [[NSAttributedString alloc] initWithString:message.content attributes:self.cellTextAttributes];
        }
        
        self.date = message.date;
        self.cellHeight = 44.0;
        self.delegate = delegate;
        
        self.avatarImage = [MQChatViewConfig sharedConfig].incomingDefaultAvatarImage;
        if (message.fromType == MQChatMessageOutgoing) {
            self.avatarImage = [MQChatViewConfig sharedConfig].outgoingDefaultAvatarImage;
        }
        
        if (message.userAvatarImage) {
            self.avatarImage = message.userAvatarImage;
        } else if (message.userAvatarPath.length > 0) {
            self.avatarPath = message.userAvatarPath;
            //这里使用美洽接口下载多媒体消息的图片，开发者也可以替换成自己的图片缓存策略

            [MQServiceToViewInterface downloadMediaWithUrlString:message.userAvatarPath progress:^(float progress) {
            } completion:^(NSData *mediaData, NSError *error) {
                if (mediaData && !error) {
                    self.avatarImage = [UIImage imageWithData:mediaData];
                } else {
                    self.avatarImage = message.fromType == MQChatMessageIncoming ? [MQChatViewConfig sharedConfig].incomingDefaultAvatarImage : [MQChatViewConfig sharedConfig].outgoingDefaultAvatarImage;
                }
                if (self.delegate) {
                    if ([self.delegate respondsToSelector:@selector(didUpdateCellDataWithMessageId:)]) {
                        //通知ViewController去刷新tableView
                        [self.delegate didUpdateCellDataWithMessageId:self.messageId];
                    }
                }
            }];
        }
        
        //文字高度
        self.textLabelForHeightCalculation.attributedText = self.cellText;
        CGSize messageTextSize = [self.textLabelForHeightCalculation sizeThatFits:CGSizeMake(maxLabelWidth, MAXFLOAT)];
        CGFloat messageTextHeight = messageTextSize.height;
        //文字宽度
        CGFloat messageTextWidth = [MQStringSizeUtil getWidthForAttributedText:self.cellText textHeight:messageTextHeight];
        NSRange periodRange = [message.content rangeOfString:@"."];
        if (periodRange.location != NSNotFound) {
            messageTextWidth += 8;
        }
        if (messageTextWidth > maxLabelWidth) {
            messageTextWidth = maxLabelWidth;
        }
        
        // menu的「常见问题」tip的高度
        CGFloat menuTipHeight = kMQBotHighMenuTitleHeight;
        
        // menu的「常见问题」page的高度
        CGFloat menuPageHeight = message.pageMaxSize * (kMQPageItemYMargin + kMQPageItemContentHeight) + kMQPageBottomButtonHeight;
        if (message.menuList.count > 1) {
            menuPageHeight += kMQPageLineHeight + kMQPageScrollMenuViewHeight;
        }
        
        //气泡高度
        CGFloat bubbleHeight = messageTextHeight + kMQCellBubbleToTextVerticalSpacing * 2;
        //气泡宽度
        CGFloat bubbleWidth = messageTextWidth + kMQCellBubbleToTextHorizontalLargerSpacing + kMQCellBubbleToTextHorizontalSmallerSpacing;
        
        //根据消息的来源，进行处理
        UIImage *bubbleImage = [MQChatViewConfig sharedConfig].incomingBubbleImage;
        if ([MQChatViewConfig sharedConfig].incomingBubbleColor) {
            bubbleImage = [MQImageUtil convertImageColorWithImage:bubbleImage toColor:[MQChatViewConfig sharedConfig].incomingBubbleColor];
        }
        if (message.fromType == MQChatMessageOutgoing) {
            //发送出去的消息
            self.cellFromType = MQChatCellOutgoing;
            bubbleImage = [MQChatViewConfig sharedConfig].outgoingBubbleImage;
            if ([MQChatViewConfig sharedConfig].outgoingBubbleColor) {
                bubbleImage = [MQImageUtil convertImageColorWithImage:bubbleImage toColor:[MQChatViewConfig sharedConfig].outgoingBubbleColor];
            }
            
            //头像的frame
            if ([MQChatViewConfig sharedConfig].enableOutgoingAvatar) {
                self.avatarFrame = CGRectMake(cellWidth-kMQCellAvatarToHorizontalEdgeSpacing-kMQCellAvatarDiameter, kMQCellAvatarToVerticalEdgeSpacing, kMQCellAvatarDiameter, kMQCellAvatarDiameter);
            } else {
                self.avatarFrame = CGRectMake(cellWidth-kMQCellAvatarToHorizontalEdgeSpacing-kMQCellAvatarDiameter, kMQCellAvatarToVerticalEdgeSpacing, 0, 0);
            }
            
            self.textLabelFrame = CGRectMake(kMQCellBubbleToTextHorizontalSmallerSpacing, kMQCellBubbleToTextVerticalSpacing, messageTextWidth, messageTextHeight);
            //气泡的frame
            self.bubbleImageFrame = CGRectMake(cellWidth-self.avatarFrame.size.width-kMQCellAvatarToHorizontalEdgeSpacing-kMQCellAvatarToBubbleSpacing-bubbleWidth, kMQCellAvatarToVerticalEdgeSpacing, bubbleWidth, bubbleHeight);
            
        } else {
            //收到的消息
            self.cellFromType = MQChatCellIncoming;
            
            //头像的frame
            if ([MQChatViewConfig sharedConfig].enableIncomingAvatar) {
                self.avatarFrame = CGRectMake(kMQCellAvatarToHorizontalEdgeSpacing, kMQCellAvatarToVerticalEdgeSpacing, kMQCellAvatarDiameter, kMQCellAvatarDiameter);
            } else {
                self.avatarFrame = CGRectMake(kMQCellAvatarToHorizontalEdgeSpacing, kMQCellAvatarToVerticalEdgeSpacing, 0, 0);
            }
            
            self.textLabelFrame = CGRectMake(kMQCellBubbleToTextHorizontalLargerSpacing, kMQCellBubbleToTextVerticalSpacing, messageTextWidth, messageTextHeight);
            //气泡的frame
            self.bubbleImageFrame = CGRectMake(self.avatarFrame.origin.x+self.avatarFrame.size.width+kMQCellAvatarToBubbleSpacing, self.avatarFrame.origin.y, bubbleWidth, bubbleHeight);
        }
        
        //tip的frame
        self.menuBackFrame = CGRectMake(kMQCellAvatarToHorizontalEdgeSpacing, CGRectGetMaxY(self.bubbleImageFrame) + 2 * kMQCellBubbleToTextVerticalSpacing, cellWidth - 2 * kMQCellAvatarToHorizontalEdgeSpacing, menuPageHeight + menuTipHeight + kMQCellBubbleToTextVerticalSpacing);
        self.menuTipLabelFrame = CGRectMake(kMQCellBubbleToTextHorizontalSmallerSpacing, kMQCellBubbleToTextVerticalSpacing, CGRectGetWidth(self.menuBackFrame) - 2 * kMQCellBubbleToTextHorizontalSmallerSpacing, menuTipHeight);
        
        
        __weak typeof(self) weakSelf = self;
        self.pageView = [[MQPageView alloc] initWithFrame:CGRectMake(CGRectGetMinX(self.menuTipLabelFrame), CGRectGetMaxY(self.menuTipLabelFrame), CGRectGetWidth(self.menuTipLabelFrame), menuPageHeight) dataArr:message.menuList pageMaxSize:(int)message.pageMaxSize block:^(NSString * _Nonnull content) {
            if (weakSelf.delegate && [weakSelf.delegate respondsToSelector:@selector(didTapHighMenuWithText:)]) {
                [weakSelf.delegate didTapHighMenuWithText:content];
            }
        }];
        
        //气泡图片
        self.bubbleImage = [bubbleImage resizableImageWithCapInsets:[MQChatViewConfig sharedConfig].bubbleImageStretchInsets];
        
        //计算cell的高度
        self.cellHeight = CGRectGetMaxY(self.menuBackFrame) + kMQCellAvatarToVerticalEdgeSpacing;
        
    }
    return self;
}

#pragma MQCellModelProtocol
- (CGFloat)getCellHeight {
    return self.cellHeight > 0 ? self.cellHeight : 0;
}

/**
 *  通过重用的名字初始化cell
 *  @return 初始化了一个cell
 */
- (MQChatBaseCell *)getCellWithReuseIdentifier:(NSString *)cellReuseIdentifer {
    return [[MQBotHighMenuCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cellReuseIdentifer];
}

- (NSDate *)getCellDate {
    return self.date;
}

- (BOOL)isServiceRelatedCell {
    return true;
}

- (NSString *)getCellMessageId {
    return self.messageId;
}

- (NSString *)getMessageConversionId {
    return self.conversionId;
}

- (void)updateCellMessageId:(NSString *)messageId {
    self.messageId = messageId;
}

- (void)updateCellConversionId:(NSString *)conversionId {
    self.conversionId = conversionId;
}

- (void)updateCellMessageDate:(NSDate *)messageDate {
    self.date = messageDate;
}

- (void)updateCellFrameWithCellWidth:(CGFloat)cellWidth {
    self.cellWidth = cellWidth;
}

@end
