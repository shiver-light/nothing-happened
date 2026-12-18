# 数据协议

文件为 `{ "schemaVersion": 1, "events": [...] }`，示例见 `shared/fixtures/events.json`，机器约束见 `shared/schemas/event.schema.json`。每个事件包含稳定 UUID `id`、`createdAt`、`updatedAt`、可空 `startedAt`/`endedAt`、`timePrecision`、可空 `initialState`/`description`/`finalState`、`status`、`captureMode`、稳定整数 `visualSeed` 和有序嵌套 `changes`。变化包含 UUID、时间戳、可空内容和记录创建时间。

时间戳使用 ISO 8601 UTC，写入秒精度；读取端应接受有无小数秒的合法 ISO 8601 值。枚举小写，值见状态机。缺失的可选字段按 `null` 处理；未知必需字段或未知版本不得导致覆盖。`dateOnly` 另存 `localDate`（`YYYY-MM-DD`），展示时优先用它保留原日历日期；旧记录没有该字段时回退到本地时区解释 `startedAt`。`unknown` 的 `startedAt` 和 `localDate` 均为空。记录创建时间与事件发生时间不能混用。

## iOS 迁移

既有 iOS 版本保存顶层数组，并用 Swift 默认 reference-date 秒数编码 Date。读取时先解码版本 envelope，再尝试旧数组；成功后写 `.legacy-backup` 并原子保存新格式。迁移失败、损坏 JSON 或未知版本时不清空文件、不允许写入覆盖。Android 新安装直接使用 envelope，无旧版 Android 数据迁移。

## 展示投影与分享

跨日投影、时间留白和空白变化替代文案均只在展示层计算，不增加事件或变化记录。分享及导入继续使用 schemaVersion 1 的事件 envelope；应用锁偏好不进入事件 JSON。详见 `docs/DATA_TRANSFER.md`。
