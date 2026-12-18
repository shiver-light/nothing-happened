package date.shiverlight.nothinghappened

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import org.junit.Rule
import org.junit.Test

class AppSmokeTest {
    @get:Rule val rule = createAndroidComposeRule<MainActivity>()
    @Test fun calmHomeHasVisibleAction() {
        rule.onNodeWithText("Nothing happened.").assertIsDisplayed()
        rule.onNodeWithText("轻触以扰动").assertIsDisplayed()
    }
}
