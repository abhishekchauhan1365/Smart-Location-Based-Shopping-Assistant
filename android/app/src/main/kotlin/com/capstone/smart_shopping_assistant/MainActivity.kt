package com.capstone.smart_shopping_assistant

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CONFIG_CHANNEL = "com.capstone.smart_shopping_assistant/config"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONFIG_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getApiConfig" -> {
                        val mapsKey = BuildConfig.MAPS_API_KEY
                        val placesKey = BuildConfig.PLACES_API_KEY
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
    }
}
