package com.capstone.smart_shopping_assistant

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

data class StoredGeofence(
    val id: String,
    val name: String,
    val address: String,
    val category: String,
    val latitude: Double,
    val longitude: Double,
    val radiusMeters: Double,
    val pendingCount: Int,
    val pendingSummary: String,
) {
    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("name", name)
        put("address", address)
        put("category", category)
        put("latitude", latitude)
        put("longitude", longitude)
        put("radiusMeters", radiusMeters)
        put("pendingCount", pendingCount)
        put("pendingSummary", pendingSummary)
    }

    companion object {
        fun fromJson(obj: JSONObject): StoredGeofence? {
            val id = obj.optString("id", "").trim()
            val name = obj.optString("name", "").trim()
            if (id.isEmpty() || name.isEmpty()) return null
            return StoredGeofence(
                id = id,
                name = name,
                address = obj.optString("address", ""),
                category = obj.optString("category", "other"),
                latitude = obj.optDouble("latitude", 0.0),
                longitude = obj.optDouble("longitude", 0.0),
                radiusMeters = obj.optDouble("radiusMeters", 250.0),
                pendingCount = obj.optInt("pendingCount", 0),
                pendingSummary = obj.optString("pendingSummary", ""),
            )
        }

        fun fromMap(map: Map<*, *>): StoredGeofence? {
            val id = (map["id"] as? String)?.trim().orEmpty()
            val name = (map["name"] as? String)?.trim().orEmpty()
            if (id.isEmpty() || name.isEmpty()) return null
            return StoredGeofence(
                id = id,
                name = name,
                address = (map["address"] as? String).orEmpty(),
                category = (map["category"] as? String) ?: "other",
                latitude = (map["latitude"] as? Number)?.toDouble() ?: 0.0,
                longitude = (map["longitude"] as? Number)?.toDouble() ?: 0.0,
                radiusMeters = (map["radiusMeters"] as? Number)?.toDouble() ?: 250.0,
                pendingCount = (map["pendingCount"] as? Number)?.toInt() ?: 0,
                pendingSummary = (map["pendingSummary"] as? String).orEmpty(),
            )
        }
    }
}

data class PendingTriggerEvent(
    val storeId: String,
    val storeName: String,
    val transitionType: String,
    val timestampMs: Long,
    val latitude: Double?,
    val longitude: Double?,
    val accuracyMeters: Double?,
    val speedMps: Double?,
    val deliveredNatively: Boolean,
    val suppressionReason: String?,
) {
    fun toJson(): JSONObject = JSONObject().apply {
        put("storeId", storeId)
        put("storeName", storeName)
        put("transitionType", transitionType)
        put("timestampMs", timestampMs)
        if (latitude != null) put("latitude", latitude)
        if (longitude != null) put("longitude", longitude)
        if (accuracyMeters != null) put("accuracyMeters", accuracyMeters)
        if (speedMps != null) put("speedMps", speedMps)
        put("deliveredNatively", deliveredNatively)
        if (suppressionReason != null) put("suppressionReason", suppressionReason)
    }

    fun toMap(): Map<String, Any?> = mapOf(
        "storeId" to storeId,
        "storeName" to storeName,
        "transitionType" to transitionType,
        "timestampMs" to timestampMs,
        "latitude" to latitude,
        "longitude" to longitude,
        "accuracyMeters" to accuracyMeters,
        "speedMps" to speedMps,
        "deliveredNatively" to deliveredNatively,
        "suppressionReason" to suppressionReason,
    )

    companion object {
        fun fromJson(obj: JSONObject): PendingTriggerEvent? {
            val storeId = obj.optString("storeId", "").trim()
            if (storeId.isEmpty()) return null
            return PendingTriggerEvent(
                storeId = storeId,
                storeName = obj.optString("storeName", storeId),
                transitionType = obj.optString("transitionType", "enter"),
                timestampMs = obj.optLong("timestampMs", System.currentTimeMillis()),
                latitude = if (obj.has("latitude")) obj.optDouble("latitude") else null,
                longitude = if (obj.has("longitude")) obj.optDouble("longitude") else null,
                accuracyMeters = if (obj.has("accuracyMeters")) obj.optDouble("accuracyMeters") else null,
                speedMps = if (obj.has("speedMps")) obj.optDouble("speedMps") else null,
                deliveredNatively = obj.optBoolean("deliveredNatively", false),
                suppressionReason = if (obj.has("suppressionReason")) {
                    obj.optString("suppressionReason")
                } else {
                    null
                },
            )
        }
    }
}

/**
 * SharedPreferences-backed persistence for native Android geofence recovery after reboot
 * and offline/terminated cooldown deduplication.
 */
object GeofenceStorePrefs {
    private const val PREFS_NAME = "smart_shopping_geofence_prefs"
    private const val KEY_MONITORING_ENABLED = "monitoring_enabled"
    private const val KEY_NOTIFICATIONS_ENABLED = "notifications_enabled"
    private const val KEY_DRIVE_BY_FILTER_ENABLED = "drive_by_filter_enabled"
    private const val KEY_MAX_DRIVE_BY_SPEED_MPS = "max_drive_by_speed_mps"
    private const val KEY_COOLDOWN_MINUTES = "cooldown_minutes"
    private const val KEY_DWELL_SECONDS = "dwell_seconds"
    private const val KEY_STORES_JSON = "stores_json"
    private const val KEY_REGISTERED_COUNT = "registered_count"
    private const val KEY_LAST_REGISTERED_AT = "last_registered_at_ms"
    private const val KEY_LAST_ERROR = "last_error"
    private const val KEY_LAST_ALERTS_JSON = "last_alerts_json"
    private const val KEY_PENDING_EVENTS_JSON = "pending_events_json"

    private fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    @Synchronized
    fun saveConfig(
        context: Context,
        monitoringEnabled: Boolean,
        notificationsEnabled: Boolean,
        driveByFilterEnabled: Boolean,
        maxDriveBySpeedMps: Double,
        cooldownMinutes: Int,
        dwellSeconds: Int,
        geofences: List<StoredGeofence>,
    ) {
        val storesArray = JSONArray()
        geofences.forEach { storesArray.put(it.toJson()) }
        prefs(context).edit()
            .putBoolean(KEY_MONITORING_ENABLED, monitoringEnabled)
            .putBoolean(KEY_NOTIFICATIONS_ENABLED, notificationsEnabled)
            .putBoolean(KEY_DRIVE_BY_FILTER_ENABLED, driveByFilterEnabled)
            .putFloat(KEY_MAX_DRIVE_BY_SPEED_MPS, maxDriveBySpeedMps.coerceIn(1.0, 50.0).toFloat())
            .putInt(KEY_COOLDOWN_MINUTES, cooldownMinutes.coerceIn(5, 1440))
            .putInt(KEY_DWELL_SECONDS, dwellSeconds.coerceIn(0, 600))
            .putString(KEY_STORES_JSON, storesArray.toString())
            .apply()
    }

    @Synchronized
    fun clearConfig(context: Context) {
        prefs(context).edit()
            .putBoolean(KEY_MONITORING_ENABLED, false)
            .putString(KEY_STORES_JSON, "[]")
            .putInt(KEY_REGISTERED_COUNT, 0)
            .remove(KEY_LAST_ERROR)
            .apply()
    }

    fun isMonitoringEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_MONITORING_ENABLED, false)

    fun areNotificationsEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_NOTIFICATIONS_ENABLED, true)

    fun isDriveByFilterEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_DRIVE_BY_FILTER_ENABLED, true)

    fun getMaxDriveBySpeedMps(context: Context): Double =
        prefs(context).getFloat(KEY_MAX_DRIVE_BY_SPEED_MPS, 7.0f).toDouble()

    fun getCooldownMinutes(context: Context): Int =
        prefs(context).getInt(KEY_COOLDOWN_MINUTES, 240)

    fun getDwellSeconds(context: Context): Int =
        prefs(context).getInt(KEY_DWELL_SECONDS, 60)

    fun getGeofences(context: Context): List<StoredGeofence> {
        val raw = prefs(context).getString(KEY_STORES_JSON, "[]") ?: "[]"
        val result = mutableListOf<StoredGeofence>()
        try {
            val array = JSONArray(raw)
            for (i in 0 until array.length()) {
                val item = StoredGeofence.fromJson(array.getJSONObject(i))
                if (item != null) result.add(item)
            }
        } catch (_: Exception) {
        }
        return result
    }

    fun findGeofenceById(context: Context, storeId: String): StoredGeofence? =
        getGeofences(context).firstOrNull { it.id == storeId }

    @Synchronized
    fun updateRegistrationStatus(
        context: Context,
        registeredCount: Int,
        lastError: String?,
        timestampMs: Long = System.currentTimeMillis(),
    ) {
        val editor = prefs(context).edit()
            .putInt(KEY_REGISTERED_COUNT, registeredCount)
            .putLong(KEY_LAST_REGISTERED_AT, timestampMs)
        if (lastError.isNullOrBlank()) {
            editor.remove(KEY_LAST_ERROR)
        } else {
            editor.putString(KEY_LAST_ERROR, lastError)
        }
        editor.apply()
    }

    fun getRegisteredCount(context: Context): Int =
        prefs(context).getInt(KEY_REGISTERED_COUNT, 0)

    fun getLastRegisteredAtMs(context: Context): Long =
        prefs(context).getLong(KEY_LAST_REGISTERED_AT, 0L)

    fun getLastError(context: Context): String? =
        prefs(context).getString(KEY_LAST_ERROR, null)

    @Synchronized
    fun isWithinCooldown(context: Context, storeId: String, nowMs: Long): Boolean {
        val cooldownMs = getCooldownMinutes(context) * 60_000L
        val raw = prefs(context).getString(KEY_LAST_ALERTS_JSON, "{}") ?: "{}"
        return try {
            val obj = JSONObject(raw)
            if (!obj.has(storeId)) return false
            val lastMs = obj.optLong(storeId, 0L)
            lastMs > 0L && (nowMs - lastMs) < cooldownMs
        } catch (_: Exception) {
            false
        }
    }

    @Synchronized
    fun recordAlertTimestamp(context: Context, storeId: String, timestampMs: Long) {
        val raw = prefs(context).getString(KEY_LAST_ALERTS_JSON, "{}") ?: "{}"
        val obj = try {
            JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
        obj.put(storeId, timestampMs)
        prefs(context).edit().putString(KEY_LAST_ALERTS_JSON, obj.toString()).apply()
    }

    @Synchronized
    fun enqueuePendingEvent(context: Context, event: PendingTriggerEvent) {
        val raw = prefs(context).getString(KEY_PENDING_EVENTS_JSON, "[]") ?: "[]"
        val array = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
        array.put(event.toJson())
        // Cap persisted offline backlog to the latest 40 triggers.
        val bounded = JSONArray()
        val startIdx = (array.length() - 40).coerceAtLeast(0)
        for (i in startIdx until array.length()) {
            bounded.put(array.get(i))
        }
        prefs(context).edit().putString(KEY_PENDING_EVENTS_JSON, bounded.toString()).apply()
    }

    @Synchronized
    fun peekPendingEventCount(context: Context): Int {
        val raw = prefs(context).getString(KEY_PENDING_EVENTS_JSON, "[]") ?: "[]"
        return try {
            JSONArray(raw).length()
        } catch (_: Exception) {
            0
        }
    }

    @Synchronized
    fun drainPendingEvents(context: Context): List<PendingTriggerEvent> {
        val raw = prefs(context).getString(KEY_PENDING_EVENTS_JSON, "[]") ?: "[]"
        val list = mutableListOf<PendingTriggerEvent>()
        try {
            val array = JSONArray(raw)
            for (i in 0 until array.length()) {
                val parsed = PendingTriggerEvent.fromJson(array.getJSONObject(i))
                if (parsed != null) list.add(parsed)
            }
        } catch (_: Exception) {
        }
        prefs(context).edit().putString(KEY_PENDING_EVENTS_JSON, "[]").apply()
        return list
    }
}
