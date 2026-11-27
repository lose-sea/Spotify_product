# Spotify_product · CocoaPods 依赖配置
#
# 核心依赖（5 个）：
# - AFNetworking (4.0.1)  : HTTP 网络请求封装
# - SDWebImage   (5.21.7) : 异步封面图片加载与内存/磁盘缓存
# - YYModel      (1.0.4)  : JSON -> Objective-C Model 映射
# - Masonry      (1.1.0)  : 纯代码链式 Auto Layout 布局
# - WCDB.objc    (2.1.16) : 纯 Objective-C 版 WCDB（SQLite 持久化）

platform :ios, '15.0'
use_frameworks! :linkage => :static

target 'Spotify_product' do
  pod 'AFNetworking', '4.0.1'
  pod 'SDWebImage', '5.21.7'
  pod 'YYModel', '1.0.4'
  pod 'Masonry', '1.1.0'
  pod 'WCDB.objc', '2.1.16'
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      # 统一 Pods 最低部署版本为 iOS 15.0（Xcode 27 支持的最低版本）
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
      config.build_settings['SWIFT_VERSION'] = '5.0'
    end
  end

  # iOS 26/27 SDK 起，<netinet6/in6.h> 被标记为私有头文件，直接 #import 会编译报错。
  # <netinet/in.h> 已包含所需定义，因此递归移除 AFNetworking 源码里的该行引用。
  # 通过 post_install 自动执行，保证每次重新 pod install 依然有效，无需手动改 Pods/。
  afnetworking_dir = File.join(installer.sandbox.root.to_s, 'AFNetworking')
  if Dir.exist?(afnetworking_dir)
    Dir.glob(File.join(afnetworking_dir, '**', '*.{m,h}')).each do |file|
      source = File.read(file)
      patched = source.gsub(/^#import\s+<netinet6\/in6\.h>\s*$\n?/, '')
      next if patched == source
      File.chmod(0644, file)
      File.write(file, patched)
      puts "[post_install] 已修复 AFNetworking 的 in6.h 兼容问题: #{file}"
    end
  end
end
