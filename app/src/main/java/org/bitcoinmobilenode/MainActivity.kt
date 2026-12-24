package org.bitcoinmobilenode

import android.os.Bundle
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.app.AppCompatDelegate
import androidx.core.os.LocaleListCompat

class MainActivity : AppCompatActivity() {
    private external fun nativeRuntimeInfo(): String

    companion object {
        init {
            System.loadLibrary("bionic_probe")
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(24), dp(24), dp(24), dp(24))
            setBackgroundColor(0xFF101820.toInt())
        }

        content.addView(label(getString(R.string.app_title), 25f, 0xFFF7931A.toInt(), true))
        content.addView(label(getString(R.string.platform), 14f, 0xFFB0BEC5.toInt()))
        content.addView(actionButton(getString(R.string.switch_language)) {
            val current = resources.configuration.locales[0].language
            val target = if (current == "zh") "en" else "zh-CN"
            AppCompatDelegate.setApplicationLocales(LocaleListCompat.forLanguageTags(target))
        })
        content.addView(spacer(16))

        content.addView(label(getString(R.string.engine_title), 17f, 0xFFFFFFFF.toInt(), true))
        content.addView(label(getString(R.string.engine_status), 14f, 0xFFFFCC80.toInt()))
        content.addView(spacer(18))

        content.addView(label(getString(R.string.native_test_title), 17f, 0xFFFFFFFF.toInt(), true))
        val nativeResult = try {
            getString(R.string.native_test_ok, nativeRuntimeInfo())
        } catch (error: Throwable) {
            getString(R.string.native_test_failed, error.message ?: error.javaClass.simpleName)
        }
        content.addView(label(nativeResult, 14f, 0xFFB2DFDB.toInt()))
        content.addView(spacer(18))

        content.addView(label(getString(R.string.profile_title), 17f, 0xFFFFFFFF.toInt(), true))
        content.addView(label(getString(R.string.profile_details), 14f, 0xFFECEFF1.toInt()))
        content.addView(spacer(18))

        content.addView(label(getString(R.string.current_status_title), 17f, 0xFFFFFFFF.toInt(), true))
        content.addView(label(getString(R.string.current_status), 14f, 0xFFCFD8DC.toInt()))
        content.addView(spacer(18))

        content.addView(label(getString(R.string.next_steps_title), 17f, 0xFFFFFFFF.toInt(), true))
        content.addView(label(getString(R.string.next_steps), 14f, 0xFFCFD8DC.toInt()))

        val scroll = ScrollView(this).apply { addView(content) }
        setContentView(scroll)
    }

    private fun label(text: String, sizeSp: Float, color: Int, bold: Boolean = false) =
        TextView(this).apply {
            this.text = text
            textSize = sizeSp
            setTextColor(color)
            if (bold) setTypeface(typeface, android.graphics.Typeface.BOLD)
            setPadding(0, dp(5), 0, dp(5))
        }

    private fun actionButton(text: String, action: () -> Unit) =
        Button(this).apply {
            this.text = text
            setOnClickListener { action() }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
        }

    private fun spacer(heightDp: Int) = android.view.View(this).apply {
        layoutParams = LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            dp(heightDp)
        )
    }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).toInt()
}
