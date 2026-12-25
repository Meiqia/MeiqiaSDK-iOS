//
//  MCTabInputContentView.h
//  Meiqia
//
//  Created by Injoy on 16/4/14.
//  Copyright © 2016年 Injoy. All rights reserved.
//

#import <UIKit/UIKit.h>
#import "MQInputContentView.h"
#import "MQGrowingTextView.h"

@interface MQTabInputContentView : MQInputContentView <MQGrowingTextViewDelegate>

@property (strong, nonatomic) MQGrowingTextView *textField;

- (instancetype)initWithFrame:(CGRect)frame;

- (void)setupButtons;

@end
