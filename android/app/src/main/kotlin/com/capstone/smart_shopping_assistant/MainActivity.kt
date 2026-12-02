package com.capstone.smart_shopping_assistant

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CONFIG_CHANNEL = "com.capstone.smart_shopping_assistant/config"
        private const val GEOFENCE_CHANNEL = "com.capstone.smart_shopping_assistant/geofencing"
    }

    private var geofenceChannel: MethodChannel? = null
    private var pendingLaunchRoute: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractRouteFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        extractRouteFromIntent(intent)?.let { route ->
            pendingLaunchRoute = route
            GeofenceEventBridge.emitRouteTap(route)
        }
    }

    private fun extractRouteFromIntent(intent: Intent?): String? {
        val route = intent?.getStringExtra(GeofenceNotificationHelper.EXTRA_ROUTE)?.trim()
        if (route.isNullOrEmpty()) return null
        pendingLaunchRoute = route
        return route
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONFIG_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getApiConfig" -> {
                        val appInfo = packageManager.getApplicationInfo(
                            packageName,
                            android.content.pm.PackageManager.GET_META_DATA,
                        )
                        val metadata = appInfo.metaData
                        val mapsKey = metadata
                            ?.getString("com.google.android.geo.API_KEY")
                            .orEmpty()
                            .takeUnless { it == "UNCONFIGURED" }
                            .orEmpty()
                        val placesKey = metadata
                            ?.getString("com.capstone.smart_shopping_assistant.PLACES_API_KEY")
                            .orEmpty()
                            .takeUnless { it == "UNCONFIGURED" }
                            .orEmpty()
                        result.success(
                            mapOf(
                                "mapsApiKey" to mapsKey,
                                "placesApiKey" to placesKey,
                                "isMapsConfigured" to mapsKey.isNotBlank(),
                                "isPlacesConfigured" to placesKey.isNotBlank(),
                            ),
                        )
                    }
                    else -> result.notImplemented()
                }
            }

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, GEOFENCE_CHANNEL)
        geofenceChannel = channel
        GeofenceEventBridge.attachChannel(channel)

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "syncGeofences" -> {
                    val monitoringEnabled = call.argument<Boolean>("monitoringEnabled") ?: false
                    val notificationsEnabled = call.argument<Boolean>("notificationsEnabled") ?: true
                    val driveByFilterEnabled = call.argument<Boolean>("driveByFilterEnabled") ?: true
                    val maxDriveBySpeedMps = (call.argument<Number>("maxDriveBySpeedMps"))?.toDouble() ?: 7.0
                    val cooldownMinutes = (call.argument<Number>("cooldownMinutes"))?.toInt() ?: 240
                    val dwellSeconds = (call.argument<Number>("dwellSeconds"))?.toInt() ?: 60
                    val rawStores = call.argument<List<Map<*, *>>>("stores") ?: emptyList()
                    val stores = rawStores.mapNotNull { StoredGeofence.fromMap(it) }

                    GeofenceRegistrar.syncGeofences(
                        context = this,
                        monitoringEnabled = monitoringEnabled,
                        notificationsEnabled = notificationsEnabled,
                        driveByFilterEnabled = driveByFilterEnabled,
                        maxDriveBySpeedMps = maxDriveBySpeedMps,
                        cooldownMinutes = cooldownMinutes,
                        dwellSeconds = dwellSeconds,
                        stores = stores,
                    ) { registeredCount, errorMessage ->
                        result.success(
                            buildStatusMap(
                                overrideRegisteredCount = registeredCount,
                                overrideLastError = errorMessage,
                            ),
                        )
                    }
                }
                "clearGeofences" -> {
                    GeofenceRegistrar.clearAll(this) { errorMessage ->
                        result.success(
                            buildStatusMap(
                                overrideRegisteredCount = 0,
                                overrideLastError = errorMessage,
                            ),
                        )
                    }
                }
                "getStatus" -> {
                    result.success(buildStatusMap())
                }
                "drainPendingEvents" -> {
                    val events = GeofenceStorePrefs.drainPendingEvents(this).map { it.toMap() }
                    result.success(events)
                }
                "recordCooldown" -> {
                    val storeId = call.argument<String>("storeId")?.trim().orEmpty()
                    val timestampMs = call.argument<Number>("timestampMs")?.toLong()
                        ?: System.currentTimeMillis()
                    if (storeId.isNotEmpty()) {
                        GeofenceStorePrefs.recordAlertTimestamp(this, storeId, timestampMs)
                    }
                    result.success(true)
                }
                "consumeInitialRoute" -> {
                    val route = pendingLaunchRoute
                    pendingLaunchRoute = null
                    result.success(route)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        geofenceChannel?.let { GeofenceEventBridge.detachChannel(it) }
        geofenceChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun buildStatusMap(
        overrideRegisteredCount: Int? = null,
        overrideLastError: String? = GeofenceStorePrefs.getLastError(this),
    ): Map<String, Any?> {
        return mapOf(
            "supported" to true,
            "registeredCount" to (overrideRegisteredCount ?: GeofenceStorePrefs.getRegisteredCount(this)),
            "isMonitoringEnabled" to GeofenceStorePrefs.isMonitoringEnabled(this),
            "hasForegroundPermission" to GeofenceRegistrar.hasForegroundLocationPermission(this),
            "hasBackgroundPermission" to GeofenceRegistrar.hasBackgroundLocationPermission(this),
            "lastError" to overrideLastError,
            "lastRegisteredAtMs" to GeofenceStorePrefs.getLastRegisteredAtMs(this),
            "pendingTriggerCount" to GeofenceStorePrefs.peekPendingEventCount(this),
        )
    }
}
