package com.nothing.widget.nothing_countdown_widget

import android.content.Context
import android.graphics.*
import android.os.Build
import androidx.core.content.res.ResourcesCompat
import java.util.*
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.roundToInt

object NothingWidgetPainter {

    // Pre-computed sin/cos values for 60 ticks
    private val sinTable = FloatArray(60) { i -> sin((2 * Math.PI * i / 60.0) - Math.PI / 2.0).toFloat() }
    private val cosTable = FloatArray(60) { i -> cos((2 * Math.PI * i / 60.0) - Math.PI / 2.0).toFloat() }

    fun drawWidget(
        context: Context,
        targetDateMillis: Long,
        themeMode: String,
        accentColor: Int,
        centerCode: String
    ): Bitmap {
        val width = 400
        val height = 400
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.scale(0.5f, 0.5f)

        // Resolve colors
        val isLight = themeMode == "light"
        val isGlass = themeMode == "glass"
        val isSystem = themeMode == "system"

        val accent = if (isSystem && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getColor(android.R.color.system_accent1_500)
        } else {
            accentColor
        }

        val backgroundColor = when {
            isLight -> 0xFFF5F5F5.toInt()
            isGlass -> 0xCC121212.toInt() // 80% opacity
            isSystem && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
                context.getColor(android.R.color.system_neutral1_900)
            }
            else -> 0xFF121212.toInt()
        }

        val textColor = when {
            isLight -> 0xFF121212.toInt()
            isSystem && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
                context.getColor(android.R.color.system_neutral1_50)
            }
            else -> 0xFFFFFFFF.toInt()
        }

        val subTextColor = when {
            isLight -> 0x99121212.toInt()
            isSystem && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
                context.getColor(android.R.color.system_neutral2_200)
            }
            else -> 0x99FFFFFF.toInt()
        }

        val borderColor = when {
            isLight -> 0x33121212.toInt()
            isSystem && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
                context.getColor(android.R.color.system_neutral1_700)
            }
            else -> 0x33FFFFFF.toInt()
        }

        val innerCircleColor = when {
            isLight -> 0xFFE8E8E8.toInt()
            isSystem && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
                context.getColor(android.R.color.system_neutral1_800)
            }
            else -> 0xFF1E1E1E.toInt()
        }

        val tickColor = when {
            isLight -> 0x33121212.toInt()
            isSystem && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
                context.getColor(android.R.color.system_accent1_900)
            }
            else -> 0x33FFFFFF.toInt()
        }

        val activeTickColor = when {
            isLight -> 0xFF121212.toInt()
            isSystem && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
                context.getColor(android.R.color.system_accent1_100)
            }
            else -> 0xFFFFFFFF.toInt()
        }

        // Draw Container (Rounded Rectangle) on 800x800 coordinate space
        val rectPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = backgroundColor
            style = Paint.Style.FILL
        }
        val cornerRadius = 64f // 32 logical dp * 2
        canvas.drawRoundRect(0f, 0f, 800f, 800f, cornerRadius, cornerRadius, rectPaint)

        // Draw Border
        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = borderColor
            style = Paint.Style.STROKE
            strokeWidth = 3f // 1.5 logical dp * 2
        }
        canvas.drawRoundRect(0f, 0f, 800f, 800f, cornerRadius, cornerRadius, borderPaint)

        // Calculate time math
        val now = System.currentTimeMillis()
        val diffMillis = targetDateMillis - now
        val totalSeconds = Math.abs(diffMillis / 1000L)
        val days = totalSeconds / 86400L
        val hours = (totalSeconds % 86400L) / 3600L
        val minutes = (totalSeconds % 3600L) / 60L
        val seconds = totalSeconds % 60L

        // Progress for activeTicks: seconds-since-midnight / 86400 * 60
        val calendar = Calendar.getInstance()
        val secondsToday = calendar.get(Calendar.HOUR_OF_DAY) * 3600 +
                           calendar.get(Calendar.MINUTE) * 60 +
                           calendar.get(Calendar.SECOND)
        val activeTicks = ((secondsToday.toDouble() / 86400.0) * 60.0).roundToInt().coerceIn(0, 60)

        // Draw Radial Gauge
        val cx = 400f
        val cy = 334f
        val outerR = 230f
        val innerR = outerR - 28f
        val dotR = outerR + 10f

        val passivePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = tickColor
            strokeWidth = 3f
            strokeCap = Paint.Cap.ROUND
        }
        val activePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = activeTickColor
            strokeWidth = 3f
            strokeCap = Paint.Cap.ROUND
        }
        val accentDotPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = accent
            style = Paint.Style.FILL
        }

        for (i in 0 until 60) {
            val cosA = cosTable[i]
            val sinA = sinTable[i]
            val isActive = i < activeTicks

            canvas.drawLine(
                cx + innerR * cosA, cy + innerR * sinA,
                cx + outerR * cosA, cy + outerR * sinA,
                if (isActive) activePaint else passivePaint
            )

            // Red dot at the leading edge
            if (i == activeTicks - 1 && activeTicks > 0) {
                canvas.drawCircle(cx + dotR * cosA, cy + dotR * sinA, 7f, accentDotPaint)
            }
        }

        // Draw Inner Circle
        val innerCirclePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = innerCircleColor
            style = Paint.Style.FILL
            // Add subtle shadow if not glass
            if (!isGlass) {
                setShadowLayer(16f, 0f, 8f, 0x26000000)
            }
        }
        val innerR_Circle = 160f
        canvas.drawCircle(cx, cy, innerR_Circle, innerCirclePaint)

        // Draw Center Code (using NDot font if available, else system monospace)
        val ndotTypeface = try {
            ResourcesCompat.getFont(context, R.font.ndot)
        } catch (e: Exception) {
            Typeface.MONOSPACE
        }

        val centerTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textColor
            textSize = 128f // 64 logical * 2
            typeface = ndotTypeface
            textAlign = Paint.Align.CENTER
        }
        // Vertically center text
        val textBounds = Rect()
        centerTextPaint.getTextBounds(centerCode, 0, centerCode.length, textBounds)
        val textHeight = textBounds.height()
        canvas.drawText(centerCode, cx, cy + (textHeight / 2f) - 6f, centerTextPaint)

        // Draw Countdown Grid at the bottom
        // Items centers: 136, 312, 488, 664
        val colCenters = floatArrayOf(136f, 312f, 488f, 664f)
        val dividerPositions = floatArrayOf(224f, 400f, 576f)

        val valuePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textColor
            textSize = 56f // 28 logical * 2
            typeface = ndotTypeface
            textAlign = Paint.Align.CENTER
        }

        val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = subTextColor
            textSize = 18f // 9 logical * 2
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }

        val dividerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = borderColor
            strokeWidth = 2f
        }

        // Draw dividers
        val divCenterY = 650f
        val divHalfHeight = 32f
        for (divX in dividerPositions) {
            canvas.drawLine(divX, divCenterY - divHalfHeight, divX, divCenterY + divHalfHeight, dividerPaint)
        }

        // Draw countdown items
        val values = arrayOf(
            String.format(Locale.US, "%03d", days),
            String.format(Locale.US, "%02d", hours),
            String.format(Locale.US, "%02d", minutes),
            String.format(Locale.US, "%02d", seconds)
        )
        val labels = arrayOf("DAYS", "HRS", "MINS", "SECS")

        for (i in 0 until 4) {
            val itemX = colCenters[i]
            // Draw value
            canvas.drawText(values[i], itemX, 646f, valuePaint) // baseline around 646f
            // Draw label
            canvas.drawText(labels[i], itemX, 678f, labelPaint) // baseline around 678f
        }

        return bitmap
    }
}
