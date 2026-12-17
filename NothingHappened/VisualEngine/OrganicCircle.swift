import SwiftUI

struct OrganicCircle: View, Animatable {
    var seeds: [Int] = []
    var changes = 0
    var turbulence: CGFloat = 1
    var displacement: CGFloat = 0
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(turbulence, displacement) }
        set { turbulence = newValue.first; displacement = newValue.second }
    }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: reduceMotion || seeds.isEmpty)) { timeline in
            let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let outlines = seeds.isEmpty ? [0] : seeds
                for (index, seed) in outlines.enumerated() {
                    let path = outline(in: size, seed: seed, time: time, offset: index)
                    context.stroke(path, with: .color(Palette.line.opacity(index == 0 ? 1 : 0.48)), lineWidth: 0.9)
                }
            }
        }
        .frame(width: 126, height: 126)
        .accessibilityLabel(seeds.isEmpty ? "平静的圆" : "正在变化的圆")
    }

    private func outline(in size: CGSize, seed: Int, time: TimeInterval, offset: Int) -> Path {
        let active = seed != 0
        let center = CGPoint(x: size.width / 2 + CGFloat(offset * 3) + displacement, y: size.height / 2 - CGFloat(offset * 2))
        let base = CGFloat(49 + min(offset, 3) * 2)
        let breath = reduceMotion ? 0 : CGFloat(sin(time * 0.8)) * 0.8
        var path = Path()
        let steps = 160
        for i in 0...steps {
            let angle = Double(i) * .pi * 2 / Double(steps)
            let drift = active ? sin(angle * 3 + Double(seed) * 0.01 + time * 0.28) * 2.5
                + sin(angle * 5 - Double(seed) * 0.02 - time * 0.19) * (1.4 + Double(min(changes, 6)) * 0.25) : 0
            let radius = base + breath + CGFloat(drift) * turbulence
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}
