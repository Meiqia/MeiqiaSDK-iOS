//
//  MQAttributedLabel.m
//  MeiQiaSDK
//

#import "MQAttributedLabel.h"
#import <CoreText/CoreText.h>

@interface MQAttributedLabelLinkItem : NSObject
@property (nonatomic, strong) NSTextCheckingResult *result;
@end

@implementation MQAttributedLabelLinkItem
@end

@interface MQAttributedLabel ()

@property (nonatomic, copy, nullable) NSAttributedString *baseAttributedText;
@property (nonatomic, strong) NSMutableArray<MQAttributedLabelLinkItem *> *links;
@property (nonatomic, strong, nullable) MQAttributedLabelLinkItem *activeLink;
@property (nonatomic, assign) CGFloat lastRenderedWidth;

@end

@implementation MQAttributedLabel

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (void)commonInit {
    self.userInteractionEnabled = YES;
    self.multipleTouchEnabled = NO;
    _links = [NSMutableArray array];
    _lastRenderedWidth = -1.0;

    _linkAttributes = @{
        NSForegroundColorAttributeName : [UIColor blueColor],
        NSUnderlineStyleAttributeName : @(NSUnderlineStyleSingle)
    };
    _activeLinkAttributes = @{
        NSForegroundColorAttributeName : [UIColor redColor],
        NSUnderlineStyleAttributeName : @(NSUnderlineStyleNone)
    };
}

#pragma mark - Attribute Normalization & Rendering

+ (NSAttributedString *)normalizedAttributedStringFrom:(NSAttributedString *)source
                                           defaultFont:(UIFont *)defaultFont
                                          defaultColor:(UIColor *)defaultColor
                                         textAlignment:(NSTextAlignment)alignment {
    if (!source) {
        return nil;
    }
    NSMutableAttributedString *mutable = [source mutableCopy];
    NSRange fullRange = NSMakeRange(0, mutable.length);
    if (fullRange.length == 0) {
        return mutable;
    }

    NSString *ctForegroundKey = (__bridge NSString *)kCTForegroundColorAttributeName;
    [mutable enumerateAttributesInRange:fullRange options:0 usingBlock:^(NSDictionary<NSAttributedStringKey,id> *attrs, NSRange range, BOOL *stop) {
        if (!attrs[NSForegroundColorAttributeName]) {
            id ctColor = attrs[ctForegroundKey];
            if (ctColor) {
                if ([ctColor isKindOfClass:[UIColor class]]) {
                    [mutable addAttribute:NSForegroundColorAttributeName value:ctColor range:range];
                } else if (CFGetTypeID((__bridge CFTypeRef)ctColor) == CGColorGetTypeID()) {
                    UIColor *uiColor = [UIColor colorWithCGColor:(__bridge CGColorRef)ctColor];
                    if (uiColor) {
                        [mutable addAttribute:NSForegroundColorAttributeName value:uiColor range:range];
                    }
                }
            } else if (defaultColor) {
                [mutable addAttribute:NSForegroundColorAttributeName value:defaultColor range:range];
            }
        }
        if (attrs[ctForegroundKey]) {
            [mutable removeAttribute:ctForegroundKey range:range];
        }
        if (!attrs[NSFontAttributeName] && defaultFont) {
            [mutable addAttribute:NSFontAttributeName value:defaultFont range:range];
        }
    }];

    return mutable;
}

- (NSAttributedString *)renderedAttributedStringForWidth:(CGFloat)width {
    if (!self.baseAttributedText) {
        return nil;
    }
    NSMutableAttributedString *working = [self.baseAttributedText mutableCopy];
    NSUInteger textLength = working.length;
    if (textLength == 0) {
        return working;
    }

    for (MQAttributedLabelLinkItem *item in self.links) {
        NSRange range = item.result.range;
        if (range.location != NSNotFound && NSMaxRange(range) <= textLength) {
            NSDictionary *attrs = (item == self.activeLink) ? self.activeLinkAttributes : self.linkAttributes;
            if (attrs.count > 0) {
                [working addAttributes:attrs range:range];
            }
        }
    }

    // Avoid UIKit's extra bottom lineSpacing on single-line CJK strings so 1-line bubbles stay vertically centered
    if (width > 0.0 && [working.string rangeOfCharacterFromSet:[NSCharacterSet newlineCharacterSet]].location == NSNotFound) {
        __block BOOL hasPositiveLineSpacing = NO;
        __block CGFloat maxLineHeight = (self.font ?: [UIFont systemFontOfSize:15.0]).lineHeight;
        NSRange fullRange = NSMakeRange(0, textLength);

        [working enumerateAttributesInRange:fullRange options:0 usingBlock:^(NSDictionary<NSAttributedStringKey,id> *attrs, NSRange range, BOOL *stop) {
            NSParagraphStyle *style = attrs[NSParagraphStyleAttributeName];
            if (style && style.lineSpacing > 0.0) {
                hasPositiveLineSpacing = YES;
            }
            UIFont *font = attrs[NSFontAttributeName];
            if ([font isKindOfClass:[UIFont class]] && font.lineHeight > maxLineHeight) {
                maxLineHeight = font.lineHeight;
            }
        }];

        if (hasPositiveLineSpacing) {
            NSMutableAttributedString *singleLineCandidate = [working mutableCopy];
            [singleLineCandidate enumerateAttribute:NSParagraphStyleAttributeName
                                            inRange:fullRange
                                            options:0
                                         usingBlock:^(NSParagraphStyle *style, NSRange range, BOOL *stop) {
                if (style && style.lineSpacing > 0.0) {
                    NSMutableParagraphStyle *mutableStyle = [style mutableCopy];
                    mutableStyle.lineSpacing = 0.0;
                    [singleLineCandidate addAttribute:NSParagraphStyleAttributeName value:mutableStyle range:range];
                }
            }];

            CGRect probeRect = [singleLineCandidate boundingRectWithSize:CGSizeMake(width + 1.0, CGFLOAT_MAX)
                                                                 options:(NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading)
                                                                 context:nil];
            if (probeRect.size.height <= maxLineHeight * 1.5) {
                working = singleLineCandidate;
            }
        }
    }

    return working;
}

- (void)refreshRenderedTextForce:(BOOL)force {
    CGFloat currentWidth = self.bounds.size.width;
    if (!force && fabs(currentWidth - self.lastRenderedWidth) < 0.5) {
        return;
    }
    self.lastRenderedWidth = currentWidth;
    [super setAttributedText:[self renderedAttributedStringForWidth:currentWidth]];
}

#pragma mark - UILabel Overrides

- (void)setText:(NSString *)text {
    [self.links removeAllObjects];
    self.activeLink = nil;

    if ([text isKindOfClass:[NSAttributedString class]]) {
        [self setAttributedText:(NSAttributedString *)text];
        return;
    }

    if (!text) {
        self.baseAttributedText = nil;
        self.lastRenderedWidth = -1.0;
        [super setAttributedText:nil];
        [super setText:nil];
        return;
    }

    UIFont *font = self.font ?: [UIFont systemFontOfSize:15.0];
    UIColor *color = self.textColor ?: [UIColor blackColor];
    NSMutableParagraphStyle *paragraphStyle = [[NSMutableParagraphStyle alloc] init];
    paragraphStyle.alignment = self.textAlignment;
    paragraphStyle.lineBreakMode = self.lineBreakMode;

    NSAttributedString *attr = [[NSAttributedString alloc] initWithString:text
                                                               attributes:@{
                                                                   NSFontAttributeName : font,
                                                                   NSForegroundColorAttributeName : color,
                                                                   NSParagraphStyleAttributeName : paragraphStyle
                                                               }];
    self.baseAttributedText = attr;
    [self detectLinksIfNeeded];
    [self refreshRenderedTextForce:YES];
}

- (void)setAttributedText:(NSAttributedString *)attributedText {
    [self.links removeAllObjects];
    self.activeLink = nil;

    if (!attributedText) {
        self.baseAttributedText = nil;
        self.lastRenderedWidth = -1.0;
        [super setAttributedText:nil];
        return;
    }

    self.baseAttributedText = [MQAttributedLabel normalizedAttributedStringFrom:attributedText
                                                                    defaultFont:(self.font ?: [UIFont systemFontOfSize:15.0])
                                                                   defaultColor:(self.textColor ?: [UIColor blackColor])
                                                                  textAlignment:self.textAlignment];
    [self detectLinksIfNeeded];
    [self refreshRenderedTextForce:YES];
}

- (void)setTextAlignment:(NSTextAlignment)textAlignment {
    [super setTextAlignment:textAlignment];
    if (self.baseAttributedText.length > 0) {
        NSMutableAttributedString *updated = [self.baseAttributedText mutableCopy];
        NSRange fullRange = NSMakeRange(0, updated.length);
        [updated enumerateAttribute:NSParagraphStyleAttributeName inRange:fullRange options:0 usingBlock:^(NSParagraphStyle *style, NSRange range, BOOL *stop) {
            NSMutableParagraphStyle *mutableStyle = style ? [style mutableCopy] : [[NSMutableParagraphStyle alloc] init];
            mutableStyle.alignment = textAlignment;
            [updated addAttribute:NSParagraphStyleAttributeName value:mutableStyle range:range];
        }];
        self.baseAttributedText = updated;
        [self refreshRenderedTextForce:YES];
    }
}

- (void)setFrame:(CGRect)frame {
    [super setFrame:frame];
    if (self.baseAttributedText) {
        [self refreshRenderedTextForce:NO];
    }
}

- (void)setBounds:(CGRect)bounds {
    [super setBounds:bounds];
    if (self.baseAttributedText) {
        [self refreshRenderedTextForce:NO];
    }
}

- (CGSize)sizeThatFits:(CGSize)size {
    if (!self.baseAttributedText) {
        return [super sizeThatFits:size];
    }
    CGFloat constraintWidth = (size.width > 0.0 && size.width < CGFLOAT_MAX) ? size.width : 10000.0;
    NSAttributedString * savedRendered = self.attributedText;
    [super setAttributedText:[self renderedAttributedStringForWidth:constraintWidth]];
    CGSize measured = [super sizeThatFits:CGSizeMake(constraintWidth, size.height > 0.0 ? size.height : CGFLOAT_MAX)];
    if (savedRendered) {
        [super setAttributedText:savedRendered];
    }
    return CGSizeMake(ceil(measured.width), ceil(measured.height));
}

#pragma mark - Link Management

- (void)setEnabledTextCheckingTypes:(NSTextCheckingTypes)enabledTextCheckingTypes {
    _enabledTextCheckingTypes = enabledTextCheckingTypes;
    if (self.baseAttributedText.length > 0) {
        [self.links removeAllObjects];
        [self detectLinksIfNeeded];
        [self refreshRenderedTextForce:YES];
    }
}

- (void)detectLinksIfNeeded {
    if (self.enabledTextCheckingTypes == 0 || self.baseAttributedText.length == 0) {
        return;
    }
    NSDataDetector *detector = [NSDataDetector dataDetectorWithTypes:self.enabledTextCheckingTypes error:nil];
    if (!detector) {
        return;
    }
    NSString *plainString = self.baseAttributedText.string;
    NSArray<NSTextCheckingResult *> *matches = [detector matchesInString:plainString
                                                                 options:0
                                                                   range:NSMakeRange(0, plainString.length)];
    for (NSTextCheckingResult *match in matches) {
        [self addLinkWithTextCheckingResult:match refresh:NO];
    }
}

- (void)addLinkWithTextCheckingResult:(NSTextCheckingResult *)result refresh:(BOOL)shouldRefresh {
    if (!result || result.range.location == NSNotFound || !self.baseAttributedText) {
        return;
    }
    if (NSMaxRange(result.range) > self.baseAttributedText.length) {
        return;
    }
    MQAttributedLabelLinkItem *item = [[MQAttributedLabelLinkItem alloc] init];
    item.result = result;
    [self.links addObject:item];
    if (shouldRefresh) {
        [self refreshRenderedTextForce:YES];
    }
}

- (void)addLinkToURL:(NSURL *)url withRange:(NSRange)range {
    if (!url || range.location == NSNotFound || range.length == 0) {
        return;
    }
    [self addLinkWithTextCheckingResult:[NSTextCheckingResult linkCheckingResultWithRange:range URL:url]
                                refresh:YES];
}

- (void)addLinkToPhoneNumber:(NSString *)phoneNumber withRange:(NSRange)range {
    if (phoneNumber.length == 0 || range.location == NSNotFound || range.length == 0) {
        return;
    }
    [self addLinkWithTextCheckingResult:[NSTextCheckingResult phoneNumberCheckingResultWithRange:range phoneNumber:phoneNumber]
                                refresh:YES];
}

- (void)addLinkToTransitInformation:(NSDictionary *)components withRange:(NSRange)range {
    if (components.count == 0 || range.location == NSNotFound || range.length == 0) {
        return;
    }
    [self addLinkWithTextCheckingResult:[NSTextCheckingResult transitInformationCheckingResultWithRange:range components:components]
                                refresh:YES];
}

#pragma mark - Hit Testing & Touch Handling

- (BOOL)containslinkAtPoint:(CGPoint)point {
    return [self linkAtPoint:point] != nil;
}

- (MQAttributedLabelLinkItem *)linkAtPoint:(CGPoint)point {
    if (self.links.count == 0 || self.attributedText.length == 0) {
        return nil;
    }
    if (!CGRectContainsPoint(CGRectInset(self.bounds, -4.0, -4.0), point)) {
        return nil;
    }

    CGRect textRect = [self textRectForBounds:self.bounds limitedToNumberOfLines:self.numberOfLines];
    if (CGRectIsEmpty(textRect)) {
        return nil;
    }

    NSMutableAttributedString *attributedString = [self.attributedText mutableCopy];
    NSRange fullRange = NSMakeRange(0, attributedString.length);
    UIFont *defaultFont = self.font ?: [UIFont systemFontOfSize:15.0];
    [attributedString enumerateAttribute:NSFontAttributeName inRange:fullRange options:0 usingBlock:^(id value, NSRange range, BOOL *stop) {
        if (!value) {
            [attributedString addAttribute:NSFontAttributeName value:defaultFont range:range];
        }
    }];
    [attributedString enumerateAttribute:NSParagraphStyleAttributeName inRange:fullRange options:0 usingBlock:^(NSParagraphStyle *style, NSRange range, BOOL *stop) {
        NSMutableParagraphStyle *mutableStyle = style ? [style mutableCopy] : [[NSMutableParagraphStyle alloc] init];
        mutableStyle.alignment = self.textAlignment;
        [attributedString addAttribute:NSParagraphStyleAttributeName value:mutableStyle range:range];
    }];

    NSTextStorage *textStorage = [[NSTextStorage alloc] initWithAttributedString:attributedString];
    NSLayoutManager *layoutManager = [[NSLayoutManager alloc] init];
    CGSize containerSize = CGSizeMake(MAX(self.bounds.size.width, textRect.size.width),
                                      MAX(self.bounds.size.height, textRect.size.height) + 20.0);
    NSTextContainer *textContainer = [[NSTextContainer alloc] initWithSize:containerSize];
    textContainer.lineFragmentPadding = 0.0;
    textContainer.maximumNumberOfLines = self.numberOfLines;
    textContainer.lineBreakMode = self.lineBreakMode;

    [layoutManager addTextContainer:textContainer];
    [textStorage addLayoutManager:layoutManager];

    CGPoint locationInTextContainer = CGPointMake(point.x, point.y - textRect.origin.y);
    CGFloat fraction = 0.0;
    NSUInteger glyphIndex = [layoutManager glyphIndexForPoint:locationInTextContainer
                                              inTextContainer:textContainer
                               fractionOfDistanceThroughGlyph:&fraction];
    if (glyphIndex >= layoutManager.numberOfGlyphs) {
        return nil;
    }

    CGRect glyphRect = [layoutManager boundingRectForGlyphRange:NSMakeRange(glyphIndex, 1)
                                                inTextContainer:textContainer];
    if (!CGRectContainsPoint(CGRectInset(glyphRect, -4.0, -4.0), locationInTextContainer)) {
        return nil;
    }

    NSUInteger charIndex = [layoutManager characterIndexForGlyphAtIndex:glyphIndex];
    for (MQAttributedLabelLinkItem *item in self.links) {
        if (NSLocationInRange(charIndex, item.result.range)) {
            return item;
        }
    }
    return nil;
}

- (void)setActiveLink:(MQAttributedLabelLinkItem *)activeLink {
    if (_activeLink == activeLink) {
        return;
    }
    _activeLink = activeLink;
    if (self.baseAttributedText) {
        [self refreshRenderedTextForce:YES];
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    UITouch *touch = [touches anyObject];
    MQAttributedLabelLinkItem *hitLink = touch ? [self linkAtPoint:[touch locationInView:self]] : nil;
    if (hitLink) {
        self.activeLink = hitLink;
    } else {
        [super touchesBegan:touches withEvent:event];
    }
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.activeLink) {
        UITouch *touch = [touches anyObject];
        MQAttributedLabelLinkItem *currentLink = touch ? [self linkAtPoint:[touch locationInView:self]] : nil;
        if (currentLink != self.activeLink) {
            self.activeLink = nil;
        }
    } else {
        [super touchesMoved:touches withEvent:event];
    }
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.activeLink) {
        MQAttributedLabelLinkItem *selectedLink = self.activeLink;
        self.activeLink = nil;
        [self dispatchLinkSelection:selectedLink.result];
    } else {
        [super touchesEnded:touches withEvent:event];
    }
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (self.activeLink) {
        self.activeLink = nil;
    } else {
        [super touchesCancelled:touches withEvent:event];
    }
}

- (void)dispatchLinkSelection:(NSTextCheckingResult *)result {
    if (!result || !self.delegate) {
        return;
    }
    switch (result.resultType) {
        case NSTextCheckingTypeLink:
            if (result.URL && [self.delegate respondsToSelector:@selector(attributedLabel:didSelectLinkWithURL:)]) {
                [self.delegate attributedLabel:self didSelectLinkWithURL:result.URL];
            }
            break;
        case NSTextCheckingTypePhoneNumber:
            if (result.phoneNumber && [self.delegate respondsToSelector:@selector(attributedLabel:didSelectLinkWithPhoneNumber:)]) {
                [self.delegate attributedLabel:self didSelectLinkWithPhoneNumber:result.phoneNumber];
            }
            break;
        case NSTextCheckingTypeTransitInformation:
            if (result.components && [self.delegate respondsToSelector:@selector(attributedLabel:didSelectLinkWithTransitInformation:)]) {
                [self.delegate attributedLabel:self didSelectLinkWithTransitInformation:result.components];
            }
            break;
        default:
            break;
    }
}

@end
