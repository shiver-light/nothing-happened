package date.shiverlight.nothinghappened.visualengine

import android.animation.ValueAnimator
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import date.shiverlight.nothinghappened.designsystem.Paper
import kotlin.math.*

data class CircleRipple(val startedAtNanos: Long, val changesCount: Int)

@Composable fun OrganicCircle(seeds: List<Int>, eventIds: List<String> = emptyList(),
                              entryStarts: Map<String, Long> = emptyMap(), ripples: Map<String, CircleRipple> = emptyMap(),
                              modifier: Modifier = Modifier, turbulence: Float = 1f, displacement: Float = 0f) {
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    val animate = ValueAnimator.areAnimatorsEnabled()
    var frameNanos by remember { mutableLongStateOf(System.nanoTime()) }
    val interval = if (seeds.isEmpty()) 1_000_000_000L / 12 else 1_000_000_000L / 24
    LaunchedEffect(animate, lifecycle, interval) {
        if (animate) lifecycle.repeatOnLifecycle(Lifecycle.State.STARTED) {
            var previous = 0L
            while (true) withFrameNanos { now ->
                if (now - previous >= interval) { frameNanos = now; previous = now }
            }
        }
    }
    val paths = remember { Array(3) { Path() } }
    Canvas(modifier.size(126.dp)) {
        val now = frameNanos
        val time = if (animate) now / 1_000_000_000.0 else 0.0
        val scale = size.width / 126f
        val count = if (seeds.isEmpty()) 1 else seeds.size.coerceAtMost(3)
        for (index in 0 until count) {
            val seed = if (seeds.isEmpty()) 0 else seeds[index]
            val id = eventIds.getOrNull(index)
            val entry = id?.let { entryStarts[it] }
            val ripple = id?.let { ripples[it] }
            val entryFactor = if (entry != null && animate) OrganicMath.entryTurbulence((now - entry) / 1_000_000_000.0) else 1.0
            val rippleElapsed = if (ripple != null && animate) (now - ripple.startedAtNanos) / 1_000_000_000.0 else null
            val centerX = 63.0 + OrganicMath.offsetsX[index] + displacement
            val centerY = 63.0 + OrganicMath.offsetsY[index]
            val path = paths[index]
            path.reset()
            for (step in 0..160) {
                val angle = step * PI * 2 / 160
                val radius = OrganicMath.radius(angle, seed, time, active = seeds.isNotEmpty(), offset = index,
                    turbulence = turbulence * entryFactor, rippleElapsed = rippleElapsed,
                    rippleCount = ripple?.changesCount ?: 0, reduceMotion = !animate)
                val x = ((centerX + cos(angle) * radius) * scale).toFloat()
                val y = ((centerY + sin(angle) * radius) * scale).toFloat()
                if (step == 0) path.moveTo(x, y) else path.lineTo(x, y)
            }
            path.close()
            drawPath(path, Paper.line.copy(alpha = OrganicMath.opacities[index]), style = Stroke(width = 0.9f * scale))
        }
    }
}
