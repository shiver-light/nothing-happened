import Foundation

enum OrganicMath {
    static let outlineRadii = [49.0, 50.0, 51.0]
    static let outlineOpacities = [1.0, 0.38, 0.20]
    static let outlineOffsets: [(x: Double, y: Double)] = [(0, 0), (2, -1), (4, -2)]

    static func entryTurbulence(elapsed: Double) -> Double {
        let progress = min(max(elapsed / 1.2, 0), 1)
        return (1 - cos(progress * .pi)) / 2
    }

    static func settlementDisplacement(progress: Double, changed: Bool) -> Double {
        changed ? sin(min(max(progress, 0), 1) * .pi) * 2.5 : 0
    }

    static func radius(angle: Double, seed: Int, time: Double, active: Bool = true,
                       offset: Int = 0, turbulence: Double = 1, rippleElapsed: Double? = nil,
                       rippleCount: Int = 0, reduceMotion: Bool = false) -> Double {
        let base = outlineRadii[min(max(offset, 0), 2)]
        let breath = reduceMotion ? 0 : sin(time * 0.7) * 0.65
        let intensity = 0.75 + 0.25 * sin(time * 0.37)
        let primary = sin(angle * 3 + Double(seed) * 0.01 + time * 0.24) * 2.2
        let secondary = sin(angle * 5 - Double(seed) * 0.02 - time * 0.17) * 1.1
        let drift = active ? (primary + secondary) * intensity * turbulence : 0
        let ripple: Double
        if active, !reduceMotion, let rippleElapsed, rippleElapsed >= 0, rippleElapsed <= 1.6 {
            let progress = rippleElapsed / 1.6
            let envelope = pow(sin(progress * .pi), 2)
            let rippleAngle = Double(seed) * 0.01 + Double(rippleCount) * 2.39996
            let localWave = pow((1 + cos(angle - rippleAngle)) / 2, 8)
            ripple = localWave * envelope * 3.5
        } else {
            ripple = 0
        }
        return base + breath + drift + ripple
    }
}
