package date.shiverlight.nothinghappened

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.SystemBarStyle
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.Surface
import androidx.compose.ui.Modifier
import androidx.lifecycle.viewmodel.compose.viewModel
import date.shiverlight.nothinghappened.core.EventViewModel
import date.shiverlight.nothinghappened.designsystem.Paper
import date.shiverlight.nothinghappened.designsystem.PaperTheme
import date.shiverlight.nothinghappened.features.AppScreens

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val paper = android.graphics.Color.rgb(243, 241, 235)
        enableEdgeToEdge(statusBarStyle = SystemBarStyle.light(paper, paper), navigationBarStyle = SystemBarStyle.light(paper, paper))
        setContent { PaperTheme { Surface(Modifier.fillMaxSize(), color = Paper.background) { AppScreens(viewModel()) } } }
    }
}
