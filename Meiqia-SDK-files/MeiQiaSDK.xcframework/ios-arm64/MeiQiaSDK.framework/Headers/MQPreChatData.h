//
//  MQPreChatData.h
//  MeiQiaSDK
//
//  Created by ian luo on 16/7/6.
//  Copyright © 2016年 MeiQia Inc. All rights reserved.
//

#if __has_include(<MeiQiaSDK/MQModel.h>)
#import <MeiQiaSDK/MQModel.h>
#else
#import "MQModel.h"
#endif

@class MQPreChatMenu,MQPreChatMenuItem,MQPreChatForm,MQPreChatFormItem;

extern NSString *const kCaptchaToken;
extern NSString *const kCaptchaValue;

typedef NS_ENUM(NSUInteger, MQPreChatFormItemInputType) {
    MQPreChatFormItemInputTypeSingleSelection,
    MQPreChatFormItemInputTypeMultipleSelection,
    MQPreChatFormItemInputTypeSingleLineText,
    MQPreChatFormItemInputTypeSingleLineNumberText,
    MQPreChatFormItemInputTypeSingleLineDateText,
    MQPreCHatFormItemInputTypeMultipleLineText,
    MQPreChatFormItemInputTypeCaptcha,
};

@interface MQPreChatData : MQModel

@property (nonatomic, strong) NSNumber *version;
@property (nonatomic, strong) NSNumber *isUseCapcha;
@property (nonatomic, strong) NSNumber *hasSubmittedForm;
@property (nonatomic, strong) MQPreChatMenu *menu;
@property (nonatomic, strong) MQPreChatForm *form;
@property (nonatomic, copy) NSString *content;
@property (nonatomic, strong) NSString *title;

@end

@interface MQPreChatMenu : MQModel

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *status;
@property (nonatomic, strong) NSArray *menuItems;

@end

@interface MQPreChatMenuItem : MQModel

@property (nonatomic, copy) NSString *desc;
@property (nonatomic, copy) NSString *targetKind;
@property (nonatomic, copy) NSString *target;
@property (nonatomic, assign) NSInteger fallback;

@end

@interface MQPreChatForm : MQModel

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *status;
@property (nonatomic, strong) NSArray *formItems;

@end

@interface MQPreChatFormItem : MQModel

@property (nonatomic, copy) NSString *displayName;
@property (nonatomic, copy) NSString *filedName;
@property (nonatomic, assign) MQPreChatFormItemInputType type;
@property (nonatomic, strong) NSNumber *isOptional;
@property (nonatomic, strong) NSArray *choices;
@property (nonatomic, strong) NSNumber *isIgnoreReturnCustomer;

@end
