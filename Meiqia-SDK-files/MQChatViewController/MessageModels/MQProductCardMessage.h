//
//  MQProductCardMessage.h
//  MQEcoboostSDK-test
//
//  Created by shunxingzhang on 2021/9/1.
//  Copyright © 2021 2020 MeiQia. All rights reserved.
//

#import "MQBaseMessage.h"

NS_ASSUME_NONNULL_BEGIN

@interface MQProductCardMessage : MQBaseMessage

@property (nonatomic, copy) NSString *pictureUrl;

@property (nonatomic, copy) NSString *title;

@property (nonatomic, copy) NSString *desc;

@property (nonatomic, copy) NSString *productUrl;

@property (nonatomic, assign) long salesCount;

/** 服务端原始卡片数据字典（若存在） */
@property (nonatomic, copy, nullable) NSDictionary *rawCardData;

-(instancetype)initWithPictureUrl:(nullable NSString *)pictureUrl
                            title:(nullable NSString *)title
                      description:(nullable NSString *)desc
                       productUrl:(nullable NSString *)productUrl
                    andSalesCount:(long)count;

/** 将当前商品卡片属性序列化为字典（包含 title、description、pic_url、product_url、sales_count） */
- (NSDictionary *)cardDictionary;

@end

NS_ASSUME_NONNULL_END
