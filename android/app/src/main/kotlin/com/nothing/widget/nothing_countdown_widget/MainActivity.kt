package com.nothing.widget.nothing_countdown_widget

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.nothing.widget/service"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startWidgetService" -> {
                    startServiceSafely()
                    result.success(true)
                }
                "stopWidgetService" -> {
                    stopServiceSafely()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        try {
            val appWidgetManager = android.appwidget.AppWidgetManager.getInstance(this)
            val componentName = android.content.ComponentName(this, NothingWidgetProvider::class.java)
            val ids = appWidgetManager.getAppWidgetIds(componentName)
            if (ids.isNotEmpty()) {
                startServiceSafely()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun startServiceSafely() {
        try {
            val intent = Intent(this, NothingWidgetService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun stopServiceSafely() {
        val intent = Intent(this, NothingWidgetService::class.java)
        try {
            stopService(intent)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }
}
