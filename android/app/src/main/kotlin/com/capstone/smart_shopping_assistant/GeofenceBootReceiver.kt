package com.capstone.smart_shopping_assistant

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Re-registers persisted geofences after device reboot or app package upgrade.
 */
class GeofenceBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED &&
            action != "android.intent.action.QUICKBOOT_POWERON"
        ) {
            return
        }

        if (!GeofenceStorePrefs.isMonitoringEnabled(context)) {
            return
        }
        if (!GeofenceRegistrar.hasBackgroundLocationPermission(context)) {
            GeofenceStorePrefs.updateRegistrationStatus(
                context,
                0,
                "Background location permission needed for reboot geofence recovery.",
            )
            return
        }

        val pendingResult = goAsync()
        try {
            GeofenceRegistrar.registerPersistedGeofences(context) { _, _ ->
                pendingResult.finish()
            }
        } catch (_: Exception) {
            pendingResult.finish()
        }
    }
}
