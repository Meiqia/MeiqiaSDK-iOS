# 美洽移动应用 SDK for iOS 开发文档

[![Platform](https://img.shields.io/badge/platform-iOS%2015.0%2B-blue.svg)](https://developer.apple.com/ios/)
[![SwiftPM compatible](https://img.shields.io/badge/SwiftPM-compatible-brightgreen.svg)](https://swift.org/package-manager/)
[![GitHub release](https://img.shields.io/github/v/release/Meiqia/MeiqiaSDK-iOS.svg)](https://github.com/Meiqia/MeiqiaSDK-iOS/releases)

## 集成美洽 SDK

### Environment Required
- iOS 15.0+
- Xcode 15+（全面采用 `XCFramework` 分发，原生支持真机 `arm64` 与 Apple Silicon / Intel 模拟器）

### Swift Package Manager（推荐）

在 Xcode 菜单栏选择 **File -> Add Package Dependencies...**，输入仓库地址：

```text
https://github.com/Meiqia/MeiqiaSDK-iOS.git
```

添加完成后，选择并引入 **`Meiqia`** 依赖产物即可。

### CocoaPods

> 注：由于 CocoaPods 官方中央库（Trunk）已进入永久只读模式，`v3.10.0` 及后续版本请通过 Git 地址与 Tag 集成：

```ruby
pod 'Meiqia', :git => 'https://github.com/Meiqia/MeiqiaSDK-iOS.git', :tag => 'v3.10.0'
```

### 手动集成

将本仓库 `Meiqia-SDK-files/` 下的 `MeiQiaSDK.xcframework`、`MQChatViewController`、`MeiqiaSDKViewInterface`、`Notification`、`MQMessageForm` 拖入工程（静态 `.xcframework` 设为 **Do Not Embed**），并在 `Link Binary With Libraries` 中添加 `libsqlite3.tbd`、`libicucore.tbd`、`libc++.tbd`、`AVFoundation`、`AudioToolbox`、`WebKit`、`Photos`、`CoreTelephony`、`SystemConfiguration`、`QuickLook`。

> 若为 Swift 项目手动集成，需在 `Bridging-Header.h` 中引入 `#import <MeiQiaSDK/MQManager.h>` 与 `#import "MQChatViewManager.h"`。

## 使用美洽

### 1. 初始化并启动对话界面

建议在用户点击「在线客服」入口时调用初始化接口，待初始化成功后再跳转至聊天界面：

```objc
#import <MeiQiaSDK/MQManager.h>
#import "MQChatViewManager.h"

- (void)openCustomerServiceChat {
    [MQManager initWithAppkey:@"Your AppKey" completion:^(NSString *clientId, NSError *error) {
        if (!error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                MQChatViewManager *chatViewManager = [[MQChatViewManager alloc] init];
                [chatViewManager pushMQChatViewControllerInViewController:self];
                // 若当前页面不在 UINavigationController 中，可使用模态弹出：
                // [chatViewManager presentMQChatViewControllerInViewController:self];
            });
        } else {
            NSLog(@"美洽 SDK 初始化失败: %@", error);
        }
    }];
}
```
> 如果您不知道 AppKey，请使用美洽管理员帐号登录美洽工作台，在「设置」 -> 「SDK」菜单中查看。
>
> **前后台与离线推送（可选）**：若需支持后台离线消息推送，可在 `AppDelegate` 的 `applicationWillEnterForeground:` / `applicationDidEnterBackground:` 中分别调用 `[MQManager openMeiqiaService]` / `[MQManager closeMeiqiaService]`，并在 `didRegisterForRemoteNotificationsWithDeviceToken:` 中调用 `[MQManager registerDeviceToken:deviceToken]`（Swift 项目请使用 `[MQManager registerDeviceTokenString:tokenString]`）。

### 2. 启动留言表单界面

目前支持两种模式：
1. **完全对话模式**：无机器人且客服不在线时，聊天界面直接输入即留言；有机器人时，点击留言跳转到表单。
2. **单一表单模式**：无论客服是否在线都直接进入留言表单，提交后不进入聊天界面。

```objc
#import "MQMessageFormViewManager.h"

MQMessageFormViewManager *messageFormViewManager = [[MQMessageFormViewManager alloc] init];
[messageFormViewManager pushMQMessageFormViewControllerInViewController:self];
```

## 常见使用场景

> 绑定开发者账号系统（希望每个账号对应独立顾客并同步历史记录）：

```objc
MQChatViewManager *chatViewManager = [[MQChatViewManager alloc] init];
// 请确保传入每个用户唯一的标识（避免使用简单自增数字，也切勿传入固定常量）
[chatViewManager setLoginCustomizedId:@"开发者的唯一用户ID"];
// 开启服务端历史消息同步（多设备登录时下拉可拉取跨端历史消息）
[chatViewManager enableSyncServerMessage:YES];
[chatViewManager pushMQChatViewControllerInViewController:self];
```

> 上传（或强制更新）顾客自定义信息：

```objc
NSDictionary *clientInfo = @{
    @"name"   : @"张三",
    @"avatar" : @"https://example.com/avatar.png",
    @"gender" : @"男",
    @"tel"    : @"13800000000",
    @"自定义属性" : @"VIP 会员"
};

MQChatViewManager *chatViewManager = [[MQChatViewManager alloc] init];
// override 为 YES 时会强制覆盖更新；传 NO 则仅首次设置生效
[chatViewManager setClientInfo:clientInfo override:YES];
[chatViewManager pushMQChatViewControllerInViewController:self];
```

> 指定客服或客服分组分配：

```objc
MQChatViewManager *chatViewManager = [[MQChatViewManager alloc] init];
[chatViewManager setScheduledAgentId:@"agentId"];         // 指定客服（优先于客服组，可在工作台查询）
// [chatViewManager setScheduledGroupId:@"groupId"];      // 指定客服分组
[chatViewManager setScheduleLogicWithRule:MQChatScheduleRulesRedirectEnterprise]; // 不在线时的转接规则
[chatViewManager setNoReallocate:YES];                    // 已在对话中时是否保持原客服不重新分配
[chatViewManager pushMQChatViewControllerInViewController:self];
```

> 设置预发送消息（支持文本、图片、商品卡片）：

```objc
#import "MQProductCardMessage.h"

MQProductCardMessage *productCard = [[MQProductCardMessage alloc] initWithPictureUrl:@"https://example.com/product.jpg"
                                                                               title:@"商品标题"
                                                                         description:@"商品描述文字"
                                                                          productUrl:@"https://example.com/item/1001"
                                                                       andSalesCount:1000];

MQChatViewManager *chatViewManager = [[MQChatViewManager alloc] init];
[chatViewManager setPreSendMessages:@[@"我是预发送文字消息", productCard]];
[chatViewManager pushMQChatViewControllerInViewController:self];
```

> 监听消息内链接与商品卡片点击（拦截默认浏览器跳转，交由宿主 App 自行处理）：

```objc
MQChatViewManager *chatViewManager = [[MQChatViewManager alloc] init];

// 监听普通文本链接、富文本/机器人链接及消息操作按钮链接点击
[chatViewManager setLinkTapCallback:^(NSString *url) {
    NSLog(@"点击了消息链接: %@", url);
}];

// 监听商品卡片点击（回传完整商品卡片模型）
[chatViewManager setProductCardTapCallback:^(MQProductCardMessage *productCard) {
    NSLog(@"点击了商品卡片: %@, %@", productCard.title, productCard.productUrl);
}];

[chatViewManager pushMQChatViewControllerInViewController:self];
```

> 获取未读消息数与监听新消息通知：

```objc
// 获取当前顾客的未读消息
[MQManager getUnreadMessagesWithCompletion:^(NSArray *messages, NSError *error) {
    NSLog(@"当前未读数: %lu", (unsigned long)messages.count);
}];

// 或按指定 customizedId 获取未读消息
[MQManager getUnreadMessagesWithCustomizedId:@"开发者的唯一用户ID" completion:^(NSArray *messages, NSError *error) {
    NSLog(@"指定用户未读数: %lu", (unsigned long)messages.count);
}];

// 在聊天页外实时监听新消息广播（用于更新小红点）
[[NSNotificationCenter defaultCenter] addObserver:self
                                         selector:@selector(didReceiveNewMQMessages:)
                                             name:MQ_RECEIVED_NEW_MESSAGES_NOTIFICATION
                                           object:nil];
```

> 自定义聊天界面样式与多语言：

```objc
MQChatViewManager *chatViewManager = [[MQChatViewManager alloc] init];
MQChatViewStyle *style = chatViewManager.chatViewStyle;
style.navBarColor = [UIColor whiteColor];
style.navTitleColor = [UIColor blackColor];
style.enableRoundAvatar = YES;
style.enableOutgoingAvatar = YES;

// 指定应用内语言（支持 zh-Hans / zh-Hant / en / ms / id / ja / th / vi / pt / hi / es / ru / ko，不设则跟随系统）
[chatViewManager setLocalizedLanguage:@"zh-Hans"];
[chatViewManager pushMQChatViewControllerInViewController:self];
```

## 常见问题列表

- **Push 打开聊天页面后没有显示导航栏**

  `pushMQChatViewControllerInViewController:` 要求传入的控制器处于未被隐藏导航栏的 `UINavigationController` 中；如无导航栈，请改用 `presentMQChatViewControllerInViewController:`。

- **键盘弹起后输入框与键盘之间出现偏移**

  通常是因为宿主项目引入了 `IQKeyboardManager` 导致冲突，建议在 `MQChatViewController` 出现时关闭或将其加入 `disabledDistanceHandlingClasses` 忽略列表。

- **真机运行聊天界面显示为英文**

  未调用 `setLocalizedLanguage:` 时 SDK 会跟随 App 声明的本地化语言，请在宿主工程 `Info.plist` 的 `CFBundleLocalizations` 中加入 `zh_CN`（或 `zh-Hans`）。

- **指定分配客服 / 客服组未生效**

  请确认在顾客上线前调用指定分配接口，并在美洽工作台检查该客服是否在线及当前接待人数是否已达到上限。

## 更多文档与更新日志

- **版本更新日志**：[GitHub Releases](https://github.com/Meiqia/MeiqiaSDK-iOS/releases) / [CHANGELOG.md](CHANGELOG.md)
- **离线推送（Webhook）签名校验示例**：[MeiqiaSDK-Push-Signature-Example](https://github.com/Meiqia/MeiqiaSDK-Push-Signature-Example)
- **完整 API 与自定义 UI 接口注释**：[`MQManager.h`](Meiqia-SDK-files/MeiQiaSDK.xcframework/ios-arm64/MeiQiaSDK.framework/Headers/MQManager.h)、[`MQChatViewManager.h`](Meiqia-SDK-files/MQChatViewController/Config/MQChatViewManager.h)
- **官方开发者文档**：[美洽开发者帮助中心](https://www.meiqia.com/help/article-categories/development/)
- **技术交流 QQ 群**：`515344099`
