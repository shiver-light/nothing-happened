package date.shiverlight.nothinghappened.visualengine

import android.animation.ValueAnimator
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.repeatOnLifecycle
import date.shiverlight.nothinghappened.designsystem.Paper
import kotlin.math.*


@Composable fun OrganicCircle(seeds: List<Int>, changes: List<Int> = emptyList(), modifier: Modifier = Modifier,
                              turbulence: Float = 1f, displacement: Float = 0f) {
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    val animate = seeds.isNotEmpty() && ValueAnimator.areAnimatorsEnabled()
    var seconds by remember { mutableDoubleStateOf(0.0) }
    LaunchedEffect(animate, lifecycle) {
        if (animate) lifecycle.repeatOnLifecycle(Lifecycle.State.STARTED) {
            while (true) withFrameNanos { seconds = it / 1_000_000_000.0 }
        }
    }
    Canvas(modifier.size(126.dp)) {
        val scale = size.width / 126f
        val outlines = seeds.ifEmpty { listOf(0) }.take(8)
        outlines.forEachIndexed { index, seed ->
            val points = outlinePoints(seed, changes.getOrElse(index) { 0 }, seconds, index, turbulence.toDouble(), displacement.toDouble())
            val path = Path().apply {
                moveTo((points[0].first * scale).toFloat(), (points[0].second * scale).toFloat())
                points.drop(1).forEach { lineTo((it.first * scale).toFloat(), (it.second * scale).toFloat()) }
                close()
            }
            drawPath(path, Paper.line.copy(alpha = if (index == 0) 1f else 0.48f), style = Stroke(width = 0.9f * scale))
        }
    }
}
