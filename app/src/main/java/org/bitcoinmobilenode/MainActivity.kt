package org.bitcoinmobilenode

import android.app.Activity
import android.os.Bundle
import android.view.Gravity
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.content.ContextCompat

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(24), dp(28), dp(24), dp(24))
            setBackgroundColor(0xFF101820.toInt())
        }

        content.addView(label("BITCOIN MOBILE NODE", 25f, 0xFFF7931A.toInt(), true))
        content.addView(label("Android ARM64 · Mainnet", 14f, 0xFFB0BEC5.toInt()))
        content.addView(spacer(28))

        content.addView(label("Node engine", 16f, 0xFFFFFFFF.toInt(), true))
        content.addView(label("Not installed — native Bitcoin Core integration is the next build milestone.", 15f, 0xFFFFCC80.toInt()))
        content.addView(spacer(20))

        content.addView(label("Planned node profile", 16f, 0xFFFFFFFF.toInt(), true))
        content.addView(label("Network: Bitcoin mainnet\nValidation: full consensus validation\nStorage: pruned, target 10 GiB\nWallet: disabled in the first release\nRPC: localhost only", 14f, 0xFFECEFF1.toInt()))
        content.addView(spacer(20))

        content.addView(label("Current status", 16f, 0xFFFFFFFF.toInt(), true))
        content.addView(label("This APK is the Android application shell. It does not yet run a Bitcoin node, download blocks, or expose RPC. No simulated sync progress is shown.", 14f, 0xFFCFD8DC.toInt()))
        content.addView(spacer(24))

        content.addView(label("Next engineering gate", 16f, 0xFFFFFFFF.toInt(), true))
        content.addView(label("Build and verify a native arm64-v8a Bitcoin Core binary against Android's Bionic libc and NDK toolchain before enabling node controls.", 14f, 0xFFCFD8DC.toInt()))

        val scroll = ScrollView(this).apply {
            addView(content)
        }
        setContentView(scroll)
    }

    private fun label(
        text: String,
        sizeSp: Float,
        color: Int,
        bold: Boolean = false
    ): TextView = TextView(this).apply {
        this.text = text
        textSize = sizeSp
        setTextColor(color)
        if (bold) setTypeface(typeface, android.graphics.Typeface.BOLD)
        setPadding(0, dp(5), 0, dp(5))
        gravity = Gravity.START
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
