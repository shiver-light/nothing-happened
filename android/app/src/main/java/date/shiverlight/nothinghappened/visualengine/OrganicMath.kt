package date.shiverlight.nothinghappened.visualengine

import kotlin.math.*

object OrganicMath {
    val radii = doubleArrayOf(49.0, 50.0, 51.0)
    val opacities = floatArrayOf(1f, 0.38f, 0.20f)
    val offsetsX = doubleArrayOf(0.0, 2.0, 4.0)
    val offsetsY = doubleArrayOf(0.0, -1.0, -2.0)

    fun entryTurbulence(elapsed: Double): Double {
        val progress = (elapsed / 1.2).coerceIn(0.0, 1.0)
        return (1 - cos(progress * PI)) / 2
    }

    fun settlementDisplacement(progress: Double, changed: Boolean): Double =
        if (changed) sin(progress.coerceIn(0.0, 1.0) * PI) * 2.5 else 0.0

    fun radius(angle: Double, seed: Int, time: Double, active: Boolean = true,
               offset: Int = 0, turbulence: Double = 1.0, rippleElapsed: Double? = null,
               rippleCount: Int = 0, reduceMotion: Boolean = false): Double {
        val base = radii[offset.coerceIn(0, 2)]
        val breath = if (reduceMotion) 0.0 else sin(time * 0.7) * 0.65
        val intensity = 0.75 + 0.25 * sin(time * 0.37)
        val primary = sin(angle * 3 + seed * 0.01 + time * 0.24) * 2.2
        val secondary = sin(angle * 5 - seed * 0.02 - time * 0.17) * 1.1
        val drift = if (active) (primary + secondary) * intensity * turbulence else 0.0
        val ripple = if (active && !reduceMotion && rippleElapsed != null && rippleElapsed in 0.0..1.6) {
            val progress = rippleElapsed / 1.6
            val envelope = sin(progress * PI).pow(2)
            val rippleAngle = seed * 0.01 + rippleCount * 2.39996
            val localWave = ((1 + cos(angle - rippleAngle)) / 2).pow(8)
            localWave * envelope * 3.5
        } else 0.0
        return base + breath + drift + ripple
    }
}

fun outlinePoints(seed: Int, changes: Int, time: Double, offset: Int = 0,
                  turbulence: Double = 1.0, displacement: Double = 0.0): List<Pair<Double, Double>> =
    (0..160).map { step ->
        val angle = step * PI * 2 / 160
        val radius = OrganicMath.radius(angle, seed, time, offset = offset, turbulence = turbulence)
        Pair(63 + OrganicMath.offsetsX[offset.coerceIn(0, 2)] + displacement + cos(angle) * radius,
            63 + OrganicMath.offsetsY[offset.coerceIn(0, 2)] + sin(angle) * radius)
    }
