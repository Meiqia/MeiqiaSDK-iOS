//
//  MQWebViewViewController.m
//  MQEcoboostSDK-test
//
//  Created by Cassie on 2023/12/14.
//  Copyright © 2023 MeiQia Inc. All rights reserved.
//

#import "MQWebViewViewController.h"
#import <Webkit/WebKit.h>

@interface MQWebViewViewController ()<WKNavigationDelegate>

@property (weak, nonatomic) IBOutlet WKWebView *webView;

@end

@implementation MQWebViewViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    NSString *urlStr = @"";
    [self.webView loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:urlStr]]];
    self.webView.navigationDelegate = self;
    [self.view addSubview:self.webView];
}

- (BOOL)isDownloadURL:(NSURL *)url {
    // 常见的需要下载的文件后缀
    NSArray *downloadExtensions = @[@"zip", @"rar", @"7z", @"pdf", @"doc", @"docx", @"xls", @"xlsx", @"ppt", @"pptx", @"apk", @"dmg", @"txt", @"mp3", @"mp4"];
    NSString *ext = [url pathExtension].lowercaseString;
    return [downloadExtensions containsObject:ext];
}

- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    NSURL *requestUrl = navigationAction.request.URL;
    NSString *scheme = [requestUrl scheme];
    UIApplication *app = [UIApplication sharedApplication];
    
    // 1. 处理特殊协议，例如电话、邮件等
    if ([scheme isEqualToString:@"tel"] || [scheme isEqualToString:@"mailto"]) {
        if ([app canOpenURL:requestUrl]) {
            [app openURL:requestUrl options:@{} completionHandler:nil];
            decisionHandler(WKNavigationActionPolicyCancel);
            return;
        }
    }
    
    // 2. 处理下载或 target="_blank"
    // 如果是新窗口请求（targetFrame == nil），或者是识别为下载文件的 URL
    // 我们改用 Safari 打开，这样可以利用 Safari 自带的下载管理功能，且不会覆盖当前页面
    if (navigationAction.targetFrame == nil || [self isDownloadURL:requestUrl]) {
        if ([app canOpenURL:requestUrl]) {
            [app openURL:requestUrl options:@{} completionHandler:nil];
            decisionHandler(WKNavigationActionPolicyCancel);
            return;
        }
    }
    
    decisionHandler(WKNavigationActionPolicyAllow);
}

@end
