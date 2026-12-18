package date.shiverlight.nothinghappened

import android.os.Bundle
import android.view.WindowManager
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.SystemBarStyle
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.Surface
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.fragment.app.FragmentActivity
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.lifecycle.viewmodel.compose.viewModel
import date.shiverlight.nothinghappened.core.EventViewModel
import date.shiverlight.nothinghappened.designsystem.Paper
import date.shiverlight.nothinghappened.designsystem.PaperTheme
import date.shiverlight.nothinghappened.features.AppScreens

class MainActivity : FragmentActivity() {
    private val preferences by lazy { getSharedPreferences("privacy", MODE_PRIVATE) }
    private var lockEnabled by mutableStateOf(false)
    private var locked by mutableStateOf(false)
    private var covered by mutableStateOf(false)
    private var authenticating = false
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        lockEnabled = preferences.getBoolean("lockEnabled", false)
        locked = lockEnabled
        if (locked) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        val paper = android.graphics.Color.rgb(243, 241, 235)
        enableEdgeToEdge(statusBarStyle = SystemBarStyle.light(paper, paper), navigationBarStyle = SystemBarStyle.light(paper, paper))
        setContent { PaperTheme { Surface(Modifier.fillMaxSize(), color = Paper.background) {
            AppScreens(viewModel(), lockEnabled, locked, covered, ::authenticate, ::toggleLock, { locked = false; window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE) })
        } } }
    }
    override fun onPause() { window.addFlags(WindowManager.LayoutParams.FLAG_SECURE); covered = true; super.onPause() }
    override fun onResume() { super.onResume(); covered = false; if (!locked) window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE) }
    override fun onStop() { if (lockEnabled) locked = true; super.onStop() }
    private fun toggleLock() { authenticate { success ->
        if (success) { lockEnabled = !lockEnabled; preferences.edit().putBoolean("lockEnabled", lockEnabled).apply(); locked = false; window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE) }
    } }
    private fun authenticate(done: (Boolean) -> Unit) {
        if (authenticating) return
        val allowed = BiometricManager.Authenticators.BIOMETRIC_WEAK or BiometricManager.Authenticators.DEVICE_CREDENTIAL
        if (BiometricManager.from(this).canAuthenticate(allowed) != BiometricManager.BIOMETRIC_SUCCESS) {
            android.widget.Toast.makeText(this, "请先设置设备锁屏保护。", android.widget.Toast.LENGTH_LONG).show()
            done(false); return
        }
        authenticating = true
        val prompt = BiometricPrompt(this, ContextCompat.getMainExecutor(this), object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                authenticating = false; done(true)
            }
            override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                authenticating = false; done(false)
            }
        })
        prompt.authenticate(BiometricPrompt.PromptInfo.Builder().setTitle("无事发生")
            .setSubtitle("访问私人记录").setAllowedAuthenticators(allowed).build())
    }
}
