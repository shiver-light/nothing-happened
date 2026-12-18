# 双平台架构

`ios/` 是 SwiftUI、ObservableObject、Canvas 和本地 JSON；`android/` 是单 Activity Compose、ViewModel/StateFlow、Canvas 和应用私有 JSON。没有共享运行时，也没有服务端。`shared/` 是数据与设计契约，不是 UI 源码。

数据流：操作输入 → 纯事件规则校验 → 生成候选事件数组 → 原子持久化 → 发布内存状态 → 页面动画与触觉反馈。加载失败时禁止写入，避免覆盖无法读取的用户数据。每个事件的 ID 和 `visualSeed` 不随编辑改变。

iOS 保留原 Application Support 的 `events.json`，读取新 envelope 或旧顶层数组。Android 使用 `AtomicFile` 写入私有目录，Manifest 禁用系统云备份。两端以 [状态机](EVENT_STATE_MACHINE.md)、[数据协议](DATA_MODEL.md)、[视觉参数](VISUAL_ENGINE.md) 和 fixtures 对齐。

平台交互可以不同：iOS 使用 sheet 和原生日期选择，Android 使用 Compose 页面与系统日期选择。关键功能都应有可见入口。当前构建与真机验证状态见 [PLATFORM_PARITY.md](PLATFORM_PARITY.md)。

## 展示与迁移

日期投影和空白文案是纯展示计算，不进入 JSON。导出写入临时分享目录；导入先校验，再以仓库一次原子写入。锁定偏好存于平台配置，不与事件数据混合。
