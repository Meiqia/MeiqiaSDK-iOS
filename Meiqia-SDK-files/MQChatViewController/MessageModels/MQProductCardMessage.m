//
//  MQProductCardMessage.m
//  MQEcoboostSDK-test
//
//  Created by shunxingzhang on 2021/9/1.
//  Copyright © 2021 2020 MeiQia. All rights reserved.
//

#import "MQProductCardMessage.h"

@implementation MQProductCardMessage

- (instancetype)initWithPictureUrl:(nullable NSString *)pictureUrl title:(nullable NSString *)title description:(nullable NSString *)desc productUrl:(nullable NSString *)productUrl andSalesCount:(long)count
{
    if (self = [super init]) {
        self.pictureUrl = pictureUrl;
        self.title  = title;
        self.desc = desc;
        self.productUrl  = productUrl;
        self.salesCount = count;
    }
    return self;
}

- (NSDictionary *)cardDictionary {
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    if (self.rawCardData) {
        [dict addEntriesFromDictionary:self.rawCardData];
    }
    if (self.pictureUrl) {
        dict[@"pic_url"] = self.pictureUrl;
    }
    if (self.title) {
        dict[@"title"] = self.title;
    }
    if (self.desc) {
        dict[@"description"] = self.desc;
    }
    if (self.productUrl) {
        dict[@"product_url"] = self.productUrl;
    }
    dict[@"sales_count"] = @(self.salesCount);
    return [dict copy];
}

@end
