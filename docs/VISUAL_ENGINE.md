# 有机圆形

两端以 Canvas/Path 绘制 160 段闭合轮廓。画布 126pt/dp，线宽 0.9。参数见 `shared/design/motion.json`；iOS 用 pt，Android 将 dp 坐标按画布像素比例换算。时间 `t` 以秒计，同一 `visualSeed`、角度和相对时间产生相同形态。

```text
breath = sin(t * 0.7) * 0.65
intensity = 0.75 + 0.25 * sin(t * 0.37)
primary = sin(3a + seed * 0.01 + t * 0.24) * 2.2
secondary = sin(5a - seed * 0.02 - t * 0.17) * 1.1
drift = (primary + secondary) * intensity
radius = baseRadius + breath + drift * turbulence + ripple
```

平静时 `turbulence = 0`，仅半径以约 9 秒周期呼吸；减少动态效果时半径固定。平静绘制约 12 FPS，扰动约 24 FPS；应用不在前台时暂停。`seed = 0` 是有效的事件种子，是否扰动由事件状态决定。变化次数不增加长期扰动强度。

创建成功后，对新事件的轮廓以 1.2 秒 easeInOut 将 `turbulence` 从 0 增至 1。追加变化成功且圆形重新可见后，以当前事件 ID 触发一次 1.6 秒局部涟漪：

```text
p = clamp(elapsed / 1.6, 0, 1)
envelope = sin(p * π)^2
rippleAngle = seed * 0.01 + changesCount * 2.39996
localWave = ((1 + cos(a - rippleAngle)) / 2)^8
ripple = localWave * envelope * 3.5
```

涟漪是同一条轮廓线的局部半径变化。动画时间仅保存在当前 UI 会话中，不写入事件数据；重新进入页面或重启应用不会重播。失败、取消和历史编辑不触发涟漪。

当前事件始终是主轮廓，最多显示三条。其半径为 49、50、51，透明度为 1、0.38、0.20，偏移为 `(0,0)`、`(2,-1)`、`(4,-2)`；超过三件时仍保留全部业务事件。结束最后一件时，以 2.4 秒将 `turbulence` 降至 0。`changed` 的水平位移为 `sin(p * π) * 2.5`，`unchanged` 无位移；两者最后都回到中心。有其他进行中事件时只移除已结束轮廓。

永久删除确认页使用相同的细线规则圆形。三秒长按期间只降低透明度；松手或中断后约 0.4 秒恢复。该动画不改变事件数据，只有完整确认及必要认证后才执行清除。
