package com.nothing.widget.nothing_countdown_widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import android.util.Log
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

fun SharedPreferences.getSafeLong(key: String, defaultValue: Long): Long {
    return try {
        getLong(key, defaultValue)
    } catch (e: Exception) {
        try {
            getInt(key, defaultValue.toInt()).toLong()
        } catch (e2: Exception) {
            defaultValue
        }
    }
}

fun SharedPreferences.getSafeInt(key: String, defaultValue: Int): Int {
    return try {
        getInt(key, defaultValue)
    } catch (e: Exception) {
        try {
            getLong(key, defaultValue.toLong()).toInt()
        } catch (e2: Exception) {
            defaultValue
        }
    }
}

class NothingWidgetProvider : HomeWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        try {
            super.onReceive(context, intent)
            val action = intent.action
            if (Intent.ACTION_BOOT_COMPLETED == action || Intent.ACTION_MY_PACKAGE_REPLACED == action) {
                val appWidgetManager = AppWidgetManager.getInstance(context)
                val componentName = ComponentName(context, NothingWidgetProvider::class.java)
                val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)
                val widgetData = HomeWidgetPlugin.getData(context)
                onUpdate(context, appWidgetManager, appWidgetIds, widgetData)
            }
        } catch (e: Exception) {
            Log.e("NothingWidgetProvider", "Error in onReceive", e)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        try {
            var targetDateMillis = widgetData.getSafeLong("target_date_millis", 1795046400000L)
            if (targetDateMillis == 0L) {
                targetDateMillis = 1795046400000L // Default Nov 19, 2026
            }
            val themeMode = widgetData.getString("theme_mode", "system") ?: "system"
            val accentColor = widgetData.getSafeInt("accent_color", 0xFFFF3F3F.toInt())
            val centerCode = widgetData.getString("center_code", "VI") ?: "VI"

            // Render current live frame directly using painter
            var bitmap: Bitmap? = null
            try {
                bitmap = NothingWidgetPainter.drawWidget(context, targetDateMillis, themeMode, accentColor, centerCode)
            } catch (e: Exception) {
                Log.e("NothingWidgetProvider", "Painter draw failed, trying fallback image", e)
            }

            // Fallback to cached disk image if painter failed
            if (bitmap == null) {
                val imagePath = widgetData.getString("widget_image", null)
                if (imagePath != null) {
                    try {
                        bitmap = BitmapFactory.decodeFile(imagePath)
                    } catch (e: Exception) {
                        Log.e("NothingWidgetProvider", "Fallback image decode failed", e)
                    }
                }
            }

            val clickIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                clickIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            for (appWidgetId in appWidgetIds) {
                val views = RemoteViews(context.packageName, R.layout.nothing_widget_layout)
                if (bitmap != null) {
                    views.setImageViewBitmap(R.id.widget_image_view, bitmap)
                }
                views.setOnClickPendingIntent(R.id.widget_image_view, pendingIntent)
                appWidgetManager.updateAppWidget(appWidgetId, views)
            }

            // Start/Refresh the service to start real-time updates
            startWidgetService(context)
        } catch (e: Exception) {
            Log.e("NothingWidgetProvider", "Error in onUpdate", e)
        }
    }

    override fun onEnabled(context: Context) {
        try {
            super.onEnabled(context)
            startWidgetService(context)
        } catch (e: Exception) {
            Log.e("NothingWidgetProvider", "Error in onEnabled", e)
        }
    }

    override fun onDisabled(context: Context) {
        try {
            val intent = Intent(context, NothingWidgetService::class.java)
            context.stopService(intent)
            super.onDisabled(context)
        } catch (e: Exception) {
            Log.e("NothingWidgetProvider", "Error in onDisabled", e)
        }
    }

    private fun startWidgetService(context: Context) {
        val intent = Intent(context, NothingWidgetService::class.java)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        } catch (e: Exception) {
            // May be blocked by Android 12+ background start restrictions;
            // MainActivity.onResume will start it when user interacts.
            Log.w("NothingWidgetProvider", "Cannot start service from background: ${e.message}")
        }
    }
}
