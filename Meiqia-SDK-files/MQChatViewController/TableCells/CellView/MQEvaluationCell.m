//
//  MQEvaluationCell.m
//  MQChatViewControllerDemo
//
//  Created by ijinmao on 16/1/19.
//  Copyright © 2016年 ijinmao. All rights reserved.
//

#import "MQEvaluationCell.h"
#import <QuartzCore/QuartzCore.h>
#import "MQAssetUtil.h"
#import "MQBundleUtil.h"

static CGFloat const kMQEvaluationRowHeight = 48.0;
static CGFloat const kMQEvaluationCardVerticalInset = 4.0;
static CGFloat const kMQEvaluationIconSize = 20.0;
static CGFloat const kMQEvaluationRadioSize = 19.0;

@implementation MQEvaluationCell {
    UIView *optionCardView;
    UIImageView *levelImageView;
    UILabel *levelLabel;
    UIView *radioView;
    CAShapeLayer *checkmarkLayer;
    UIView *bottomLine;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if (self = [super initWithStyle:style reuseIdentifier:reuseIdentifier]) {
        self.backgroundColor = [UIColor clearColor];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        optionCardView = [[UIView alloc] init];
        optionCardView.layer.cornerRadius = 10.0;
        optionCardView.layer.borderWidth = 1.0;
        optionCardView.backgroundColor = [UIColor colorWithRed:247.0/255.0 green:248.0/255.0 blue:250.0/255.0 alpha:1.0];
        optionCardView.layer.borderColor = [UIColor clearColor].CGColor;
        [self.contentView addSubview:optionCardView];

        levelImageView = [[UIImageView alloc] init];
        levelImageView.contentMode = UIViewContentModeScaleAspectFit;
        [optionCardView addSubview:levelImageView];

        levelLabel = [[UILabel alloc] init];
        levelLabel.textColor = [UIColor colorWithRed:78.0/255.0 green:89.0/255.0 blue:105.0/255.0 alpha:1.0];
        levelLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightRegular];
        [optionCardView addSubview:levelLabel];

        radioView = [[UIView alloc] init];
        radioView.layer.cornerRadius = kMQEvaluationRadioSize / 2.0;
        radioView.layer.borderWidth = 1.5;
        radioView.layer.borderColor = [UIColor colorWithRed:201.0/255.0 green:205.0/255.0 blue:212.0/255.0 alpha:1.0].CGColor;
        radioView.backgroundColor = [UIColor whiteColor];
        [optionCardView addSubview:radioView];

        UIBezierPath *checkPath = [UIBezierPath bezierPath];
        [checkPath moveToPoint:CGPointMake(5.2, 9.7)];
        [checkPath addLineToPoint:CGPointMake(8.2, 12.6)];
        [checkPath addLineToPoint:CGPointMake(13.8, 6.7)];

        checkmarkLayer = [CAShapeLayer layer];
        checkmarkLayer.path = checkPath.CGPath;
        checkmarkLayer.fillColor = [UIColor clearColor].CGColor;
        checkmarkLayer.strokeColor = [UIColor whiteColor].CGColor;
        checkmarkLayer.lineWidth = 2.0;
        checkmarkLayer.lineCap = kCALineCapRound;
        checkmarkLayer.lineJoin = kCALineJoinRound;
        checkmarkLayer.hidden = YES;
        [radioView.layer addSublayer:checkmarkLayer];

        bottomLine = [[UIView alloc] init];
        bottomLine.hidden = YES;
        [self.contentView addSubview:bottomLine];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    CGFloat height = self.contentView.bounds.size.height;
    CGFloat cardHeight = MAX(0.0, height - kMQEvaluationCardVerticalInset * 2.0);

    optionCardView.frame = CGRectMake(0, kMQEvaluationCardVerticalInset, width, cardHeight);
    levelImageView.frame = CGRectMake(14.0, (cardHeight - kMQEvaluationIconSize) / 2.0, kMQEvaluationIconSize, kMQEvaluationIconSize);
    radioView.frame = CGRectMake(width - 14.0 - kMQEvaluationRadioSize, (cardHeight - kMQEvaluationRadioSize) / 2.0, kMQEvaluationRadioSize, kMQEvaluationRadioSize);

    CGFloat labelX = CGRectGetMaxX(levelImageView.frame) + 12.0;
    CGFloat labelMaxW = MAX(0.0, CGRectGetMinX(radioView.frame) - 10.0 - labelX);
    levelLabel.frame = CGRectMake(labelX, (cardHeight - 24.0) / 2.0, labelMaxW, 24.0);
    bottomLine.frame = CGRectMake(0, height - 0.5, width, 0.5);
}

- (void)setOptionSelected:(BOOL)optionSelected accentColor:(UIColor *)accentColor {
    UIColor *tint = accentColor ?: [UIColor colorWithRed:62.0/255.0 green:139.0/255.0 blue:255.0/255.0 alpha:1.0];
    if (optionSelected) {
        optionCardView.backgroundColor = [tint colorWithAlphaComponent:0.08];
        optionCardView.layer.borderColor = [tint colorWithAlphaComponent:0.42].CGColor;
        levelLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightMedium];
        levelLabel.textColor = [UIColor colorWithRed:29.0/255.0 green:33.0/255.0 blue:41.0/255.0 alpha:1.0];
        radioView.backgroundColor = tint;
        radioView.layer.borderWidth = 0.0;
        checkmarkLayer.hidden = NO;
    } else {
        optionCardView.backgroundColor = [UIColor colorWithRed:247.0/255.0 green:248.0/255.0 blue:250.0/255.0 alpha:1.0];
        optionCardView.layer.borderColor = [UIColor clearColor].CGColor;
        levelLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightRegular];
        levelLabel.textColor = [UIColor colorWithRed:78.0/255.0 green:89.0/255.0 blue:105.0/255.0 alpha:1.0];
        radioView.backgroundColor = [UIColor whiteColor];
        radioView.layer.borderWidth = 1.5;
        radioView.layer.borderColor = [UIColor colorWithRed:201.0/255.0 green:205.0/255.0 blue:212.0/255.0 alpha:1.0].CGColor;
        checkmarkLayer.hidden = YES;
    }
}

- (void)setLevel:(NSInteger)level {
    levelImageView.image = [MQAssetUtil getEvaluationImageWithLevel:level];
    switch (level) {
        case 0:
            levelLabel.text = [MQBundleUtil localizedStringForKey:@"mq_evaluation_bad"];
            break;
        case 1:
            levelLabel.text = [MQBundleUtil localizedStringForKey:@"mq_evaluation_middle"];
            break;
        case 2:
            levelLabel.text = [MQBundleUtil localizedStringForKey:@"mq_evaluation_good"];
            break;
        default:
            break;
    }
}

+ (CGFloat)getCellHeight {
    return kMQEvaluationRowHeight;
}

- (void)hideBottomLine {
    bottomLine.hidden = YES;
}

@end
