// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Meiqia",
    defaultLocalization: "zh-Hans",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        // 完整版：核心 SDK + 开源聊天界面 UI（推荐，对应原 CocoaPods `pod 'Meiqia'`）
        .library(
            name: "Meiqia",
            targets: ["MQChatViewController"]
        ),
        // 别名产物：方便直接按模块名引入聊天 UI
        .library(
            name: "MQChatViewController",
            targets: ["MQChatViewController"]
        ),
        // 仅核心逻辑层 SDK（适合完全自定义聊天 UI 的宿主工程，对应原 `pod 'Meiqia/MeiqiaSDK'`）
        .library(
            name: "MeiQiaSDK",
            targets: ["MeiQiaSDK", "MeiQiaSDKSystemLinker"]
        )
    ],
    targets: [
        // 1. 核心 SDK 二进制 XCFramework (支持真机 arm64 + 模拟器 arm64/x86_64)
        .binaryTarget(
            name: "MeiQiaSDK",
            path: "Meiqia-SDK-files/MeiQiaSDK.xcframework"
        ),
        // 为仅集成核心 SDK 的宿主工程自动透传必需的系统库与框架，免去手动配置 Link Binary With Libraries
        .target(
            name: "MeiQiaSDKSystemLinker",
            dependencies: ["MeiQiaSDK"],
            path: "Meiqia-SDK-files/SPMCoreStub",
            publicHeadersPath: "include",
            linkerSettings: [
                .linkedFramework("Foundation"),
                .linkedFramework("UIKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreTelephony"),
                .linkedFramework("SystemConfiguration"),
                .linkedLibrary("sqlite3"),
                .linkedLibrary("icucore")
            ]
        ),
        // 2. AMR 语音编解码二进制 XCFramework
        .binaryTarget(
            name: "opencore_amrnb",
            path: "Meiqia-SDK-files/MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/lib/opencore-amrnb.xcframework"
        ),
        .binaryTarget(
            name: "opencore_amrwb",
            path: "Meiqia-SDK-files/MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/lib/opencore-amrwb.xcframework"
        ),
        // 3. 开源聊天界面 UI + 留言表单 + SDK 桥接层 + 应用内通知
        .target(
            name: "MQChatViewController",
            dependencies: [
                "MeiQiaSDK",
                "MeiQiaSDKSystemLinker",
                "opencore_amrnb",
                "opencore_amrwb"
            ],
            path: "Meiqia-SDK-files",
            exclude: [
                "MeiQiaSDK.xcframework",
                "SPMCoreStub",
                "MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/lib"
            ],
            sources: [
                "MQChatViewController/Animation",
                "MQChatViewController/Categories",
                "MQChatViewController/Config",
                "MQChatViewController/Controllers",
                "MQChatViewController/MessageModels",
                "MQChatViewController/TableCells",
                "MQChatViewController/Utils",
                "MQChatViewController/Vendors",
                "MQChatViewController/Views",
                "MQMessageForm",
                "MeiqiaSDKViewInterface",
                "Notification"
            ],
            resources: [
                .copy("MQChatViewController/Assets/MQChatViewAsset.bundle")
            ],
            publicHeadersPath: "include",
            cSettings: [
                .headerSearchPath("include"),
                .headerSearchPath("MQChatViewController/Animation"),
                .headerSearchPath("MQChatViewController/Categories"),
                .headerSearchPath("MQChatViewController/Config"),
                .headerSearchPath("MQChatViewController/Config/CustomizedText"),
                .headerSearchPath("MQChatViewController/Config/Style"),
                .headerSearchPath("MQChatViewController/Config/Style/PreDefined"),
                .headerSearchPath("MQChatViewController/Controllers"),
                .headerSearchPath("MQChatViewController/Controllers/PreChatForm"),
                .headerSearchPath("MQChatViewController/MessageModels"),
                .headerSearchPath("MQChatViewController/TableCells/CellModel"),
                .headerSearchPath("MQChatViewController/TableCells/CellView"),
                .headerSearchPath("MQChatViewController/Utils"),
                .headerSearchPath("MQChatViewController/Utils/UIMaker"),
                .headerSearchPath("MQChatViewController/Vendors"),
                .headerSearchPath("MQChatViewController/Vendors/EmojiView"),
                .headerSearchPath("MQChatViewController/Vendors/MLAudioRecorder"),
                .headerSearchPath("MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/include/opencore-amrnb"),
                .headerSearchPath("MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/include/opencore-amrwb"),
                .headerSearchPath("MQChatViewController/Vendors/VoiceConvert"),
                .headerSearchPath("MQChatViewController/Vendors/VoiceConvert/amrwapper"),
                .headerSearchPath("MQChatViewController/Views/MCKeyboardController"),
                .headerSearchPath("MQChatViewController/Views/MQAttributedLabel"),
                .headerSearchPath("MQChatViewController/Views/MQCustom"),
                .headerSearchPath("MQChatViewController/Views/MQEvaluationView"),
                .headerSearchPath("MQChatViewController/Views/MQImageViewer"),
                .headerSearchPath("MQChatViewController/Views/MQInputBar"),
                .headerSearchPath("MQChatViewController/Views/MQInputBar/FunctionView"),
                .headerSearchPath("MQChatViewController/Views/MQInputBar/MQInputContentView"),
                .headerSearchPath("MQChatViewController/Views/MQPageView"),
                .headerSearchPath("MQChatViewController/Views/MQPullRefreshView"),
                .headerSearchPath("MQChatViewController/Views/MQRecordView"),
                .headerSearchPath("MQChatViewController/Views/MQTagListView"),
                .headerSearchPath("MQChatViewController/Views/MQToast"),
                .headerSearchPath("MQChatViewController/Views/MQVideoPlayer"),
                .headerSearchPath("MQChatViewController/Views/MQWebView"),
                .headerSearchPath("MQChatViewController/Views/RoundProgressView"),
                .headerSearchPath("MQMessageForm/Config"),
                .headerSearchPath("MQMessageForm/Config/MessageFormInputModel"),
                .headerSearchPath("MQMessageForm/Config/Styles"),
                .headerSearchPath("MQMessageForm/Config/Styles/PreDefined"),
                .headerSearchPath("MQMessageForm/Controllers"),
                .headerSearchPath("MQMessageForm/Views"),
                .headerSearchPath("MQMessageForm/Views/MQMessageFormChoiceView"),
                .headerSearchPath("MQMessageForm/Views/MQMessageFormInputView"),
                .headerSearchPath("MQMessageForm/Views/MQMessageFormTimeView"),
                .headerSearchPath("MeiqiaSDKViewInterface"),
                .headerSearchPath("Notification")
            ],
            cxxSettings: [
                .headerSearchPath("include"),
                .headerSearchPath("MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/include/opencore-amrnb"),
                .headerSearchPath("MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/include/opencore-amrwb"),
                .headerSearchPath("MQChatViewController/Vendors/VoiceConvert"),
                .headerSearchPath("MQChatViewController/Vendors/VoiceConvert/amrwapper")
            ],
            linkerSettings: [
                .linkedFramework("WebKit"),
                .linkedFramework("AudioToolbox"),
                .linkedFramework("Photos"),
                .linkedFramework("UniformTypeIdentifiers"),
                .linkedLibrary("c++")
            ]
        )
    ]
)
