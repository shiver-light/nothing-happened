import Foundation

enum OrganicMath {
    static func radius(angle: Double, seed: Int, changes: Int, time: Double,
                       offset: Int = 0, turbulence: Double = 1, reduceMotion: Bool = false) -> Double {
        let base = Double(49 + min(offset, 3) * 2)
        let breath = reduceMotion ? 0 : sin(time * 0.8) * 0.8
        let drift = seed == 0 ? 0 : sin(angle * 3 + Double(seed) * 0.01 + time * 0.28) * 2.5
            + sin(angle * 5 - Double(seed) * 0.02 - time * 0.19) * (1.4 + Double(min(changes, 6)) * 0.25)
        return base + breath + drift * turbulence
    }
}
