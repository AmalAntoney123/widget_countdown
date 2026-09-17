package com.nothing.widget.nothing_countdown_widget

import android.app.*
import android.appwidget.AppWidgetManager
import android.content.*
import android.graphics.*
import android.os.*
import android.util.Log
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import es.antonborri.home_widget.HomeWidgetPlugin
import java.util.*
import android.content.pm.ServiceInfo

class NothingWidgetService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private var isUpdating = false
    private var screenReceiver: BroadcastReceiver? = null

    private val updateRunnable = object : Runnable {
        override fun run() {
            updateAllWidgets()
            if (isUpdating) {
                // Align with the start of the next second
                val delay = 1000 - (System.currentTimeMillis() % 1000)
                handler.postDelayed(this, delay)
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        Log.d("NothingWidgetService", "Service onCreate")
        
        createNotificationChannel()
        
        // Start foreground with appropriate type
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    createNotification(),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
                )
            } else {
                startForeground(NOTIFICATION_ID, createNotification())
            }
        } catch (e: Exception) {
            Log.e("NothingWidgetService", "startForeground with dataSync failed, falling back", e)
            try {
                startForeground(NOTIFICATION_ID, createNotification())
            } catch (e2: Exception) {
                Log.e("NothingWidgetService", "startForeground fallback failed", e2)
            }
        }

        // Register screen receiver to save battery when screen is off
        try {
            val filter = IntentFilter().apply {
                addAction(Intent.ACTION_SCREEN_ON)
                addAction(Intent.ACTION_SCREEN_OFF)
            }
            screenReceiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) {
                    when (intent.action) {
                        Intent.ACTION_SCREEN_ON -> startUpdates()
                        Intent.ACTION_SCREEN_OFF -> stopUpdates()
                    }
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(screenReceiver, filter, Context.RECEIVER_EXPORTED)
            } else {
                registerReceiver(screenReceiver, filter)
            }
        } catch (e: Exception) {
            Log.e("NothingWidgetService", "Error registering screen receiver", e)
        }

        // Initial check for interactivity
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (pm.isInteractive) {
            startUpdates()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d("NothingWidgetService", "Service onStartCommand")
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (pm.isInteractive) {
            startUpdates()
        }
        return START_STICKY
    }

    override fun onDestroy() {
        Log.d("NothingWidgetService", "Service onDestroy")
        stopUpdates()
        screenReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (e: Exception) {
                // Ignore if already unregistered
            }
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun startUpdates() {
        if (!isUpdating) {
            isUpdating = true
            handler.post(updateRunnable)
            Log.d("NothingWidgetService", "Updates started")
        }
    }

    private fun stopUpdates() {
        if (isUpdating) {
            isUpdating = false
            handler.removeCallbacks(updateRunnable)
            Log.d("NothingWidgetService", "Updates stopped")
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Widget Countdown Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Silent background service to update the countdown widget in real-time."
                setShowBadge(false)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun createNotification(): Notification {
        val pendingIntent = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Nothing Countdown")
            .setContentText("Real-time countdown active")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    private fun updateAllWidgets() {
        try {
            val context = this
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, NothingWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)
            
            if (appWidgetIds.isEmpty()) {
                Log.d("NothingWidgetService", "No active widgets, stopping service")
                stopSelf()
                return
            }

            val widgetData = HomeWidgetPlugin.getData(context)
            var targetDateMillis = widgetData.getSafeLong("target_date_millis", 1795046400000L)
            if (targetDateMillis == 0L) {
                targetDateMillis = 1795046400000L
            }

            val themeMode = widgetData.getString("theme_mode", "system") ?: "system"
            val accentColor = widgetData.getSafeInt("accent_color", 0xFFFF3F3F.toInt())
            val centerCode = widgetData.getString("center_code", "VI") ?: "VI"

            // Generate the bitmap
            val bitmap = NothingWidgetPainter.drawWidget(context, targetDateMillis, themeMode, accentColor, centerCode)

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
                views.setImageViewBitmap(R.id.widget_image_view, bitmap)
                views.setOnClickPendingIntent(R.id.widget_image_view, pendingIntent)
                appWidgetManager.updateAppWidget(appWidgetId, views)
            }
        } catch (e: Exception) {
            Log.e("NothingWidgetService", "Error in updateAllWidgets", e)
        }
    }

    companion object {
        private const val CHANNEL_ID = "countdown_widget_updates"
        private const val NOTIFICATION_ID = 2026
    }
}
