package com.capstone.smart_shopping_assistant

import android.Manifest
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.content.ContextCompat
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationServices

/**
 * Registers and removes native Android Play Services geofences up to the platform cap (95).
 */
object GeofenceRegistrar {
    private const val GEOFENCE_PENDING_INTENT_REQUEST_CODE = 4205
    private const val MAX_PLAY_SERVICES_GEOFENCES = 95

    fun hasForegroundLocationPermission(context: Context): Boolean =
        ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_FINE_LOCATION,
        ) == PackageManager.PERMISSION_GRANTED

    fun hasBackgroundLocationPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return hasForegroundLocationPermission(context)
        }
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_BACKGROUND_LOCATION,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun pendingIntent(context: Context): PendingIntent {
        val intent = Intent(context.applicationContext, GeofenceBroadcastReceiver::class.java)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(
            context.applicationContext,
            GEOFENCE_PENDING_INTENT_REQUEST_CODE,
            intent,
            flags,
        )
    }

    fun syncGeofences(
        context: Context,
        monitoringEnabled: Boolean,
        notificationsEnabled: Boolean,
        driveByFilterEnabled: Boolean,
        maxDriveBySpeedMps: Double,
        cooldownMinutes: Int,
        dwellSeconds: Int,
        stores: List<StoredGeofence>,
        onComplete: (registeredCount: Int, errorMessage: String?) -> Unit,
    ) {
        GeofenceStorePrefs.saveConfig(
            context = context,
            monitoringEnabled = monitoringEnabled,
            notificationsEnabled = notificationsEnabled,
            driveByFilterEnabled = driveByFilterEnabled,
            maxDriveBySpeedMps = maxDriveBySpeedMps,
            cooldownMinutes = cooldownMinutes,
            dwellSeconds = dwellSeconds,
            geofences = stores,
        )
        registerPersistedGeofences(context, onComplete)
    }

    fun registerPersistedGeofences(
        context: Context,
        onComplete: (registeredCount: Int, errorMessage: String?) -> Unit = { _, _ -> },
    ) {
        val appContext = context.applicationContext
        val client = LocationServices.getGeofencingClient(appContext)
        val geofenceIntent = pendingIntent(appContext)
        val monitoringEnabled = GeofenceStorePrefs.isMonitoringEnabled(appContext)
        val stored = GeofenceStorePrefs.getGeofences(appContext).take(MAX_PLAY_SERVICES_GEOFENCES)

        client.removeGeofences(geofenceIntent).addOnCompleteListener {
            if (!monitoringEnabled || stored.isEmpty()) {
                GeofenceStorePrefs.updateRegistrationStatus(appContext, 0, null)
                onComplete(0, null)
                return@addOnCompleteListener
            }

            if (!hasForegroundLocationPermission(appContext)) {
                val msg = "Fine location permission is required before registering geofences."
                GeofenceStorePrefs.updateRegistrationStatus(appContext, 0, msg)
                onComplete(0, msg)
                return@addOnCompleteListener
            }

            val dwellDelayMs = (GeofenceStorePrefs.getDwellSeconds(appContext) * 1000)
                .coerceIn(10_000, 300_000)
            val nativeGeofences = stored.map { store ->
                Geofence.Builder()
                    .setRequestId(store.id)
                    .setCircularRegion(
                        store.latitude,
                        store.longitude,
                        store.radiusMeters.toFloat().coerceIn(50f, 5000f),
                    )
                    .setExpirationDuration(Geofence.NEVER_EXPIRE)
                    .setLoiteringDelay(dwellDelayMs)
                    .setTransitionTypes(
                        Geofence.GEOFENCE_TRANSITION_ENTER or
                            Geofence.GEOFENCE_TRANSITION_DWELL or
                            Geofence.GEOFENCE_TRANSITION_EXIT,
                    )
                    .build()
            }

            val request = GeofencingRequest.Builder()
                .setInitialTrigger(
                    GeofencingRequest.INITIAL_TRIGGER_ENTER or
                        GeofencingRequest.INITIAL_TRIGGER_DWELL,
                )
                .addGeofences(nativeGeofences)
                .build()

            try {
                client.addGeofences(request, geofenceIntent)
                    .addOnSuccessListener {
                        GeofenceStorePrefs.updateRegistrationStatus(
                            appContext,
                            nativeGeofences.size,
                            null,
                        )
                        onComplete(nativeGeofences.size, null)
                    }
                    .addOnFailureListener { error ->
                        val msg = error.localizedMessage ?: "Failed to register native geofences."
                        GeofenceStorePrefs.updateRegistrationStatus(appContext, 0, msg)
                        onComplete(0, msg)
                    }
            } catch (sec: SecurityException) {
                val msg = sec.localizedMessage ?: "Location permission denied for geofencing."
                GeofenceStorePrefs.updateRegistrationStatus(appContext, 0, msg)
                onComplete(0, msg)
            }
        }
    }

    fun clearAll(
        context: Context,
        onComplete: (errorMessage: String?) -> Unit,
    ) {
        val appContext = context.applicationContext
        GeofenceStorePrefs.clearConfig(appContext)
        LocationServices.getGeofencingClient(appContext)
            .removeGeofences(pendingIntent(appContext))
            .addOnSuccessListener {
                GeofenceStorePrefs.updateRegistrationStatus(appContext, 0, null)
                onComplete(null)
            }
            .addOnFailureListener { error ->
                val msg = error.localizedMessage ?: "Failed to remove geofences."
                GeofenceStorePrefs.updateRegistrationStatus(appContext, 0, msg)
                onComplete(msg)
            }
    }
}
