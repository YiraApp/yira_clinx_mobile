package com.paccore.yiralife

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/**
 * Opens "Share my profile" links (https://clinix.yira.ai/shared-profile/...) in the app.
 * Android sends a tapped link here when the app is installed and the website lists the app
 * (/.well-known/assetlinks.json); otherwise the link opens in the browser as before.
 *
 * The link is handed to MainActivity in the app's own task, where app_links passes it to
 * Flutter. Putting the link filter on MainActivity itself (singleTop) would start a second copy
 * of the app inside the task of the app the link was tapped in (WhatsApp, Gmail).
 */
class OpenSharedLinkActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val link = intent?.data
        if (intent?.action == Intent.ACTION_VIEW && link != null && link.scheme == "https") {
            startActivity(
                Intent(this, MainActivity::class.java).apply {
                    action = Intent.ACTION_VIEW
                    data = link
                    // Reuse the running MainActivity (onNewIntent) instead of stacking a second one.
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                },
            )
        }
        finish()
    }
}
