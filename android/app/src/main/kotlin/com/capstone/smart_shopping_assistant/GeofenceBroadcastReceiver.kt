package com.capstone.smart_shopping_assistant

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofenceStatusCodes
import com.google.android.gms.location.GeofencingEvent

/**
 * Receives Play Services geofence transitions and either forwards them to the active
 * Flutter engine or delivers a deduplicated native notification when the app is terminated.
 */
class GeofenceBroadcastReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val geofencingEvent = GeofencingEvent.fromIntent(intent) ?: return
        if (geofencingEvent.hasError()) {
            val message = GeofenceStatusCodes.getStatusCodeString(geofencingEvent.errorCode)
            GeofenceStorePrefs.updateRegistrationStatus(
                context,
                GeofenceStorePrefs.getRegisteredCount(context),
                "Geofence event error: $message",
            )
            return
        }

        val transitionType = when (geofencingEvent.geofenceTransition) {
            Geofence.GEOFENCE_TRANSITION_ENTER -> "enter"
            Geofence.GEOFENCE_TRANSITION_DWELL -> "dwell"
            Geofence.GEOFENCE_TRANSITION_EXIT -> "exit"
            else -> return
        }

        val triggeringGeofences = geofencingEvent.triggeringGeofences ?: return
        val location = geofencingEvent.triggeringLocation
        val nowMs = System.currentTimeMillis()
        val notificationsEnabled = GeofenceStorePrefs.areNotificationsEnabled(context)
        val hasEngine = GeofenceEventBridge.hasActiveEngine()

        for (geofence in triggeringGeofences) {
            val storeId = geofence.requestId
            val stored = GeofenceStorePrefs.findGeofenceById(context, storeId)
            val storeName = stored?.name ?: storeId

            if (transitionType == "exit") {
                if (hasEngine) {
                    GeofenceEventBridge.emitOrEnqueue(
                        context,
                        PendingTriggerEvent(
                            storeId = storeId,
                            storeName = storeName,
                            transitionType = transitionType,
                            timestampMs = nowMs,
                            latitude = location?.latitude,
                            longitude = location?.longitude,
                            accuracyMeters = location?.accuracy?.toDouble(),
                            speedMps = if (location?.hasSpeed() == true) location.speed.toDouble() else null,
                            deliveredNatively = false,
                            suppressionReason = null,
                        ),
                    )
                }
                continue
            }

            if (hasEngine) {
                GeofenceEventBridge.emitOrEnqueue(
                    context,
                    PendingTriggerEvent(
                        storeId = storeId,
                        storeName = storeName,
                        transitionType = transitionType,
                        timestampMs = nowMs,
                        latitude = location?.latitude,
                        longitude = location?.longitude,
                        accuracyMeters = location?.accuracy?.toDouble(),
                        speedMps = if (location?.hasSpeed() == true) location.speed.toDouble() else null,
                        deliveredNatively = false,
                        suppressionReason = null,
                    ),
                )
                continue
            }

            // App process is not running: handle reminder natively using cached store snapshot.
            var delivered = false
            var suppression: String? = null
            if (!notificationsEnabled) {
                suppression = "Notifications disabled by user"
            } else if (GeofenceStorePrefs.isDriveByFilterEnabled(context) &&
                transitionType == "enter") {
                suppression = "Waiting for dwell confirmation to avoid a drive-by reminder"
            } else if (GeofenceStorePrefs.isDriveByFilterEnabled(context) &&
                location?.accuracy != null && location.accuracy > 100f) {
                suppression = "Location accuracy is too low for a reliable reminder"
            } else if (GeofenceStorePrefs.isDriveByFilterEnabled(context) &&
                location?.hasSpeed() == true &&
                location.speed.toDouble() > GeofenceStorePrefs.getMaxDriveBySpeedMps(context)) {
                suppression = "Likely drive-by: speed exceeds configured limit"
            } else if (stored == null || stored.pendingCount <= 0) {
                suppression = "No pending items matched this store"
            } else if (GeofenceStorePrefs.isWithinCooldown(context, storeId, nowMs)) {
                suppression = "Suppressed by duplicate cooldown window"
            } else {
                delivered = GeofenceNotificationHelper.showNativeReminder(context, stored)
                if (delivered) {
                    GeofenceStorePrefs.recordAlertTimestamp(context, storeId, nowMs)
                } else {
                    suppression = "POST_NOTIFICATIONS permission not granted"
                }
            }

            GeofenceEventBridge.emitOrEnqueue(
                context,
                PendingTriggerEvent(
                    storeId = storeId,
                    storeName = storeName,
                    transitionType = transitionType,
                    timestampMs = nowMs,
                    latitude = location?.latitude,
                    longitude = location?.longitude,
                    accuracyMeters = location?.accuracy?.toDouble(),
                    speedMps = if (location?.hasSpeed() == true) location.speed.toDouble() else null,
                    deliveredNatively = delivered,
                    suppressionReason = suppression,
                ),
            )
        }
    }
}
