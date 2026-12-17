# Kumone macOS 12 兼容移植说明

这是面向 macOS 12 Monterey 的第一版源码移植，不是官方支持版本。当前修改环境是 Linux，无法调用 Xcode 编译 macOS 产物，因此仍需要在 macOS 15+ / Xcode 26 或 GitHub 的 `macos-26` runner 上完成编译验证。

## 已修改

- SwiftPM 与打包脚本的部署目标从 macOS 15 降到 macOS 12。
- `LSMinimumSystemVersion`、`actool`、链接器、App Intents 元数据和目标 triple 改为读取 `MACOSX_DEPLOYMENT_TARGET`。
- 新增 `KumoneLegacyTiming`，替换 macOS 13+ 的 `Task.sleep(for:)`、`Duration` 和 `ContinuousClock` 常用接口。
- 新增 `KumoneDisplayLink`，用 120 Hz Timer 替换 macOS 14+ 的 `NSView.displayLink(target:selector:)` / `CADisplayLink`。
- 移除 macOS 12 构建中的 MLX/StemKit 强依赖和 Metal 资源打包失败条件；AutoMix 继续使用原有的 EQ/音频回退路径。
- 暂时排除需要较新系统可用性标注的 App Intents/Siri 源码和启动注册。

## 已明确裁剪的功能

- 基于 MLX 的本地 AI 人声/鼓点分离不会被编译进这个旧系统版本。
- Siri/快捷指令 App Intents 暂不注册。
- macOS 26 的液态玻璃等新外观仍使用上游已有的旧系统回退实现。

## 使用 GitHub Actions 构建

把本分支推到自己的 fork，分支名使用 `macos12-compat`，或在 Actions 页面手动运行 `macOS 12 Legacy Build`。产物为 `Kumone-macOS12-universal.zip`，包含 x86_64 和 arm64 slice。

本地构建仍必须使用新版 macOS 和 Xcode 26：

```bash
MACOSX_DEPLOYMENT_TARGET=12.0 \
ARCHES="x86_64 arm64" \
KUMONE_REQUIRE_MLX=0 \
Scripts/build-app.sh release
```

产物位于 `.build/app/Kumone.app`。

## 仍可能出现的编译问题

静态扫描不能替代 Swift 编译器。若 CI 报错，优先处理：

1. 其他 macOS 13/14 专属 AppKit、AVFoundation 或 Swift 并发符号。
2. 被排除的 Intents 目录之外是否仍有类型引用。
3. Swift 6.2 参数包和并发检查在 release 模式下的警告升级。
4. 第三方依赖的二进制兼容性。

拿到 Xcode 的第一批错误后，应按文件继续补 `if #available` 或旧系统替代实现。
