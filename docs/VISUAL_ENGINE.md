# 有机圆形

两端用 Canvas/Path 采样 160 段闭合轮廓，画布 126pt/dp，基准半径 `49 + min(offset,3)*2`，轮廓中心偏移 `(offset*3, -offset*2)`。第 `i` 点角度 `a = i*2π/160`：

```text
breath = sin(t*0.8)*0.8
drift = sin(3a+seed*0.01+t*0.28)*2.5
      + sin(5a-seed*0.02-t*0.19)*(1.4+min(changes,6)*0.25)
radius = base + breath + drift*turbulence
point = center + (cos(a), sin(a))*radius
```

平静 seed 为 0，扰动轮廓每个事件使用自己的 seed 和变化次数。至多绘制八层，第一层不透明，其余透明度 0.48；线宽 0.9。Android 将 dp 数值按画布像素比例缩放。`t` 为当前动画秒数；固定 `seed/t/changes` 的数值测试无需比较平台绝对时钟相位。

最后一个事件结束时，用 2400ms 缓动将 turbulence 降至 0；`changed` 同时位移 5。若还有其他事件，仅移除已结束轮廓；取消或写入失败不触发过渡。减少动态效果时关闭连续轮廓更新，后台停止帧循环。参数在 `shared/design/motion.json`。
