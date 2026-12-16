package com.saaradhigo.rider

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build

/// Android channels the backend names in each push (`channel_id`). The ids
/// must stay exactly rides, safety and payments. Creating a channel that
/// already exists is a no-op, so this is safe on every start.
object NotificationChannels {
    fun create(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        manager.createNotificationChannels(
            listOf(
                NotificationChannel(
                    "rides",
                    context.getString(R.string.channel_rides),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
                NotificationChannel(
                    "safety",
                    context.getString(R.string.channel_safety),
                    NotificationManager.IMPORTANCE_HIGH,
                ),
                NotificationChannel(
                    "payments",
                    context.getString(R.string.channel_payments),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            ),
        )
    }
}
