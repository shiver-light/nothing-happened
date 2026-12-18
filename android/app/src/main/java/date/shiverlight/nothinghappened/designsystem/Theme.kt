package date.shiverlight.nothinghappened.designsystem

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

object Paper {
    val background = Color(0xFFF3F1EB)
    val secondary = Color(0xFFEBE8E0)
    val ink = Color(0xFF30312E)
    val muted = Color(0xFF77766E)
    val faint = Color(0xFFA5A39B)
    val line = Color(0xFF55564F)
    val divider = Color(0xFFDCD8CE)
}
val Serif = FontFamily.Serif
@Composable fun PaperTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = lightColorScheme(primary = Paper.ink, onPrimary = Paper.background,
        background = Paper.background, onBackground = Paper.ink, surface = Paper.background,
        onSurface = Paper.ink, outline = Paper.divider),
        typography = Typography(bodyLarge = androidx.compose.ui.text.TextStyle(fontFamily = Serif, fontSize = 17.sp),
            titleLarge = androidx.compose.ui.text.TextStyle(fontFamily = Serif, fontSize = 27.sp)), content = content)
}
@Composable fun QuietButton(title: String, onClick: () -> Unit, modifier: Modifier = Modifier, enabled: Boolean = true) {
    OutlinedButton(onClick = onClick, enabled = enabled, modifier = modifier.fillMaxWidth(), shape = RectangleShape,
        colors = ButtonDefaults.outlinedButtonColors(contentColor = Paper.ink),
        border = androidx.compose.foundation.BorderStroke(0.8.dp, Paper.line)) {
        Text(title, fontFamily = Serif, fontSize = 17.sp, modifier = Modifier.padding(vertical = 7.dp))
    }
}
