import SwiftUI

struct CircleRipple {
    let startedAt: Date
    let changesCount: Int
}

struct OrganicCircle: View, Animatable {
    var seeds: [Int] = []
    var eventIDs: [UUID] = []
    var changes = 0
    var paused = false
    var entryStarts: [UUID: Date] = [:]
    var ripples: [UUID: CircleRipple] = [:]
    var turbulence: CGFloat = 1
    var displacement: CGFloat = 0
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(turbulence, displacement) }
        set { turbulence = newValue.first; displacement = newValue.second }
    }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: seeds.isEmpty ? 1.0 / 12 : 1.0 / 24,
                                paused: paused || reduceMotion || scenePhase != .active)) { timeline in
            let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let outlines = seeds.isEmpty ? [0] : Array(seeds.prefix(3))
                for (index, seed) in outlines.enumerated() {
                    let id = eventIDs.indices.contains(index) ? eventIDs[index] : nil
                    let entry = id.flatMap { entryStarts[$0] }
                    let ripple = id.flatMap { ripples[$0] }
                    let entryFactor = entry.map { OrganicMath.entryTurbulence(elapsed: timeline.date.timeIntervalSince($0)) } ?? 1
                    let path = outline(in: size, seed: seed, active: !seeds.isEmpty, time: time, offset: index,
                                       turbulence: Double(turbulence) * entryFactor,
                                       rippleElapsed: ripple.map { timeline.date.timeIntervalSince($0.startedAt) },
                                       rippleCount: ripple?.changesCount ?? 0)
                    context.stroke(path, with: .color(Palette.line.opacity(OrganicMath.outlineOpacities[index])), lineWidth: 0.9)
                }
            }
        }
        .frame(width: 126, height: 126)
        .accessibilityLabel(seeds.isEmpty ? "平静的圆" : "正在变化的圆")
    }

    private func outline(in size: CGSize, seed: Int, active: Bool, time: TimeInterval, offset: Int,
                         turbulence: Double, rippleElapsed: Double?, rippleCount: Int) -> Path {
        let position = OrganicMath.outlineOffsets[offset]
        let center = CGPoint(x: size.width / 2 + position.x + Double(displacement), y: size.height / 2 + position.y)
        var path = Path()
        for i in 0...160 {
            let angle = Double(i) * .pi * 2 / 160
            let radius = OrganicMath.radius(angle: angle, seed: seed, time: time, active: active, offset: offset,
                                            turbulence: turbulence, rippleElapsed: rippleElapsed,
                                            rippleCount: rippleCount, reduceMotion: reduceMotion)
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}
