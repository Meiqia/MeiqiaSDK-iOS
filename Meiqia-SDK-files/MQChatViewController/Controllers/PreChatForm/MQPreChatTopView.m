//
//  MQPreChatTopView.m
//  MQEcoboostSDK-test
//
//  Created by shunxingzhang on 2023/3/1.
//  Copyright © 2023 MeiQia Inc. All rights reserved.
//

#import "MQPreChatTopView.h"
#import "MQStringSizeUtil.h"
#import "MQEmbededWebView.h"
#import "MQChatViewConfig.h"

@interface MQPreChatTopView()

@property (nonatomic, strong) MQEmbededWebView *contentWebView;
@property (nonatomic, assign) CGFloat cacheMaxWidth;
@property (nonatomic, assign) CGFloat cacheContentHeight;
@property (nonatomic, copy) NSString *content;

@end

@implementation MQPreChatTopView

- (instancetype)initWithHTMLText:(NSString *)text maxWidth:(CGFloat)maxWidth {
    if (self = [super init]) {
        self.cacheMaxWidth = maxWidth;
        self.content = text;
        self.cacheContentHeight = [MQStringSizeUtil getHeightForAttributedText:[self getAttributedText] textWidth:maxWidth];
        
        NSString *htmlStr = [NSString stringWithFormat:@"<head><style>img{width:%f !important;height:auto}p{font-size:%dpx}ol,ul{padding-left:0;padding-inline-start:0;list-style-position:inside;margin:4px 0}li>p{display:inline;margin:0}</style></head>%@", maxWidth, 14, text];
        
        [self addSubview:self.contentWebView];
        [self.contentWebView loadHTML:htmlStr WithCompletion:^(CGFloat height) {
        }];
        self.contentWebView.frame = CGRectMake(0, 0, maxWidth, self.cacheContentHeight);
        
        [self.contentWebView setTappedLink:^(NSURL *url) {
            [[MQChatViewConfig sharedConfig] handleWebLinkTapWithURL:url messageId:nil];
        }];
    }
    return self;
}

- (NSAttributedString *)getAttributedText {
    NSString *str = [NSString stringWithFormat:@"<head><style>img{width:%f !important;height:auto}p{font-size:%dpx}ol,ul{padding-left:0;padding-inline-start:0;list-style-position:inside;margin:4px 0}li>p{display:inline;margin:0}</style></head>%@", self.cacheMaxWidth, 14, self.content];
    return [[NSAttributedString alloc] initWithData:[str dataUsingEncoding:NSUnicodeStringEncoding] options:@{NSDocumentTypeDocumentAttribute:NSHTMLTextDocumentType} documentAttributes:nil error:nil];
}

- (CGFloat)getTopViewHeight {
    return self.cacheContentHeight;
}

- (MQEmbededWebView *)contentWebView {
    if (!_contentWebView) {
        _contentWebView = [MQEmbededWebView new];
    }
    return _contentWebView;
}


@end
