package com.capstone.smart_shopping_assistant

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat

/**
 * Fallback native notification publisher used by [GeofenceBroadcastReceiver] when the
 * Flutter UI/engine is terminated so proximity reminders still arrive reliably.
 */
object GeofenceNotificationHelper {
    const val CHANNEL_ID = "smart_shopping_reminders"
    const val CHANNEL_NAME = "Store Proximity Reminders"
    const val CHANNEL_DESCRIPTION =
        "Alerts when you enter a saved store geofence with pending shopping items."
    const val EXTRA_ROUTE = "extra_route"

    fun hasNotificationPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun showNativeReminder(
        context: Context,
        store: StoredGeofence,
    ): Boolean {
        if (!hasNotificationPermission(context) || store.pendingCount <= 0) {
            return false
        }

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val existing = manager.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = CHANNEL_DESCRIPTION
                }
                manager.createNotificationChannel(channel)
            }
        }

        val tapIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_ROUTE, "/stores/${store.id}")
        }
        val requestCode = stableNotificationId(store.id)
        val pendingIntent = PendingIntent.getActivity(
            context,
            requestCode,
            tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val title = "Near ${store.name} • ${store.pendingCount} item(s)"
        val body = if (store.pendingSummary.isNotBlank()) {
            store.pendingSummary
        } else {
            "Open your shopping list for ${store.name}."
        }

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .build()

        NotificationManagerCompat.from(context).notify(requestCode, notification)
        return true
    }

    private fun stableNotificationId(storeId: String): Int {
        var hash = 0
        for (ch in storeId) {
            hash = ((hash * 31) + ch.code) and 0x7fffffff
        }
        return if (hash == 0) 1001 else hash
    }
}
