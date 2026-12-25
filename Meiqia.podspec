# coding: utf-8
#
# 由于 CocoaPods Trunk 已进入只读模式，CocoaPods 用户可通过 Git 地址与 Tag 直接平滑升级：
#   pod 'Meiqia', :git => 'https://github.com/Meiqia/MeiqiaSDK-iOS.git', :tag => 'v3.10.0'
# 新接入工程推荐使用 Swift Package Manager (Package.swift)。

Pod::Spec.new do |s|
  s.name              = "Meiqia"
  s.version           = "3.10.0"
  s.summary           = "美洽官方 SDK for iOS"
  s.description       = "美洽官方 iOS 客服 SDK（支持 Apple Silicon 原生模拟器与 XCFramework）"

  s.homepage          = "https://github.com/Meiqia/MeiqiaSDK-iOS"
  s.license           = { :type => "MIT", :file => "LICENSE" }
  s.author            = { "Meiqia" => "support@meiqia.com" }
  s.source            = { :git => "https://github.com/Meiqia/MeiqiaSDK-iOS.git", :tag => "v#{s.version}" }
  s.social_media_url  = "https://meiqia.com"
  s.documentation_url = "https://github.com/Meiqia/MeiqiaSDK-iOS/wiki"
  s.platform          = :ios, "15.0"
  s.requires_arc      = true

  s.subspec "MeiqiaSDK" do |ss|
    ss.frameworks          = "Foundation", "UIKit", "AVFoundation", "CoreTelephony", "SystemConfiguration"
    ss.vendored_frameworks = "Meiqia-SDK-files/MeiQiaSDK.xcframework"
    ss.libraries           = "sqlite3", "icucore"
  end

  s.subspec "MQChatViewController" do |ss|
    ss.dependency "Meiqia/MeiqiaSDK"
    ss.private_header_files = [
      "Meiqia-SDK-files/MQChatViewController/Vendors/VoiceConvert/amrwapper/wav.h",
      "Meiqia-SDK-files/MQChatViewController/Vendors/VoiceConvert/amrwapper/MEIQIA_amrFileCodec.h",
      "Meiqia-SDK-files/MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/include/**/*.h"
    ]
    ss.source_files = [
      "Meiqia-SDK-files/MeiqiaSDKViewInterface/*.{h,m}",
      "Meiqia-SDK-files/MQChatViewController/**/*.{h,m,mm,cpp}",
      "Meiqia-SDK-files/MQMessageForm/**/*.{h,m}",
      "Meiqia-SDK-files/Notification/*.{h,m}"
    ]
    ss.exclude_files = "Meiqia-SDK-files/include/**/*"
    ss.vendored_frameworks = [
      "Meiqia-SDK-files/MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/lib/opencore-amrnb.xcframework",
      "Meiqia-SDK-files/MQChatViewController/Vendors/MLAudioRecorder/amr_en_de/lib/opencore-amrwb.xcframework"
    ]
    ss.frameworks = "WebKit", "AudioToolbox", "Photos", "UniformTypeIdentifiers"
    ss.libraries  = "c++"
    ss.resources  = "Meiqia-SDK-files/MQChatViewController/Assets/MQChatViewAsset.bundle"
  end
end
