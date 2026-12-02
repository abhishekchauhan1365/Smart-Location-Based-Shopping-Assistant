package com.capstone.smart_shopping_assistant

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel

/**
 * Coordinates live delivery of native geofence events to an attached Flutter engine
 * or stores them in [GeofenceStorePrefs] for replay when the app next launches.
 */
object GeofenceEventBridge {
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var channel: MethodChannel? = null

    fun attachChannel(methodChannel: MethodChannel) {
        channel = methodChannel
    }

    fun detachChannel(methodChannel: MethodChannel) {
        if (channel === methodChannel) {
            channel = null
        }
    }

    fun hasActiveEngine(): Boolean = channel != null

    fun emitOrEnqueue(context: Context, event: PendingTriggerEvent) {
        val activeChannel = channel
        if (activeChannel != null && !event.deliveredNatively) {
            mainHandler.post {
                try {
                    activeChannel.invokeMethod("onGeofenceTriggered", event.toMap())
                } catch (_: Exception) {
                    GeofenceStorePrefs.enqueuePendingEvent(context, event)
                }
            }
            return
        }
        GeofenceStorePrefs.enqueuePendingEvent(context, event)
    }

    fun emitRouteTap(route: String) {
        val activeChannel = channel ?: return
        mainHandler.post {
            try {
                activeChannel.invokeMethod("onNotificationRouteTapped", route)
            } catch (_: Exception) {
            }
        }
    }
}
