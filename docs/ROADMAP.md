# 开发进度

## 当前源码

iOS 原应用已移至 `ios/`，保留 Bundle ID、签名、部署目标和本地文件位置；已拆出模型、纯状态规则、版本 JSON 仓库和页面文件。Android 单模块 Compose 工程包含与 iOS 对应的主要页面、事件状态、Canvas 图形和私有文件持久化。共享 schema、视觉参数和样本已建立。

## 待验证与修整

2026-12-18：iOS Simulator 构建与 4 项 XCTest 通过。Android Debug、Release、JUnit、lint 及真机 Compose 冒烟测试通过；Debug APK 已安装到 MEY-AN00 并启动。Release APK 未签名。仍需人工走查多事件、事后记录、编辑、时区变化、减少动态效果、TalkBack/VoiceOver 与不同尺寸；不能把首页冒烟测试当作这些流程已经验证。
