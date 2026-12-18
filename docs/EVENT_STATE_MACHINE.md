# 事件状态机

```mermaid
stateDiagram-v2
    [*] --> happening: 实时创建
    [*] --> unchanged: 事后补录
    [*] --> changed: 事后补录
    happening --> happening: 追加变化/取消结束/我还不知道
    happening --> unchanged: 和之前一样
    happening --> changed: 有些不同了
```

`resolving` 只属于临时页面，不入库。`happening` 无 `endedAt`；事后补录可没有实际结束时间。已结束事件不能重复结束、继续追加变化，也不能通过普通编辑重新开启。删除事件连同嵌套变化一起删除。多个事件彼此独立；首页状态由正在发生的集合派生。

开始和结束时间均已知时，结束不得早于开始。未知时间用 `null`，不填造时长。状态更新必须与结束时间一次写入；存储失败时内存和动画保持原状，输入留在页面可重试。实时时长由时间戳和当前时间计算，不靠后台计时器。
