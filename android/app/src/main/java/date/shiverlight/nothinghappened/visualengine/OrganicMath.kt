package date.shiverlight.nothinghappened.visualengine

import kotlin.math.*

fun outlinePoints(seed: Int, changes: Int, time: Double, offset: Int = 0, turbulence: Double = 1.0, displacement: Double = 0.0): List<Pair<Double, Double>> {
    val base = 49.0 + min(offset, 3) * 2
    val breath = sin(time * 0.8) * 0.8
    return (0..160).map { step ->
        val angle = step * PI * 2 / 160
        val drift = if (seed == 0) 0.0 else sin(angle * 3 + seed * 0.01 + time * 0.28) * 2.5 +
            sin(angle * 5 - seed * 0.02 - time * 0.19) * (1.4 + min(changes, 6) * 0.25)
        val radius = base + breath + drift * turbulence
        Pair(63 + offset * 3 + displacement + cos(angle) * radius, 63 - offset * 2 + sin(angle) * radius)
    }
}

