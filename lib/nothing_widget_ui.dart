import 'dart:math';
import 'package:flutter/material.dart';

/// Pre-computed sin/cos lookup table for 60 tick positions.
final List<double> _sinTable = List.generate(60, (i) => sin((2 * pi * i / 60) - pi / 2));
final List<double> _cosTable = List.generate(60, (i) => cos((2 * pi * i / 60) - pi / 2));

/// Resolves theme colors into a single struct.
class _WidgetColors {
  final Color background;
  final Color text;
  final Color subText;
  final Color border;
  final Color innerCircle;
  final Color tick;
  final Color activeTick;
  final Color accent;

  const _WidgetColors({
    required this.background,
    required this.text,
    required this.subText,
    required this.border,
    required this.innerCircle,
    required this.tick,
    required this.activeTick,
    required this.accent,
  });

  factory _WidgetColors.fromDynamic(ColorScheme scheme) {
    return _WidgetColors(
      background: scheme.surface,
      text: scheme.onSurface,
      subText: scheme.onSurfaceVariant,
      border: scheme.outline.withValues(alpha: 0.3),
      innerCircle: scheme.secondaryContainer,
      tick: scheme.onSurface.withValues(alpha: 0.2),
      activeTick: scheme.primary,
      accent: scheme.primary,
    );
  }

  factory _WidgetColors.fromStyle({
    required bool isLight,
    required bool isGlass,
    required Color accentColor,
  }) {
    return _WidgetColors(
      background: isLight
          ? const Color(0xFFF5F5F5)
          : (isGlass ? const Color(0xCC121212) : const Color(0xFF121212)),
      text: isLight ? const Color(0xFF121212) : Colors.white,
      subText: isLight ? const Color(0x99121212) : const Color(0x99FFFFFF),
      border: isLight ? const Color(0x33121212) : const Color(0x33FFFFFF),
      innerCircle: isLight ? const Color(0xFFE8E8E8) : const Color(0xFF1E1E1E),
      tick: isLight ? const Color(0x33121212) : const Color(0x33FFFFFF),
      activeTick: isLight ? const Color(0xFF121212) : Colors.white,
      accent: accentColor,
    );
  }
}

class NothingWidgetUI extends StatelessWidget {
  final DateTime targetDate;
  final String centerCode;
  final int currentSecond;
  final bool isLight;
  final bool isGlass;
  final bool isDynamic;
  final ColorScheme? dynamicColorScheme;
  final Color accentColor;
  final String label;

  /// The date from which the countdown progress starts (the "full" ring).
  /// Defaults to the epoch of the widget's creation — callers should pass
  /// DateTime.now() at the time the user sets the target.
  final DateTime? countdownStartDate;

  const NothingWidgetUI({
    super.key,
    required this.targetDate,
    required this.centerCode,
    required this.currentSecond,
    this.isLight = false,
    this.isGlass = false,
    this.isDynamic = false,
    this.dynamicColorScheme,
    this.accentColor = const Color(0xFFFF3F3F),
    this.label = 'TARGET DATE',
    this.countdownStartDate,
  });

  @override
  Widget build(BuildContext context) {
    final colors = (isDynamic && dynamicColorScheme != null)
        ? _WidgetColors.fromDynamic(dynamicColorScheme!)
        : _WidgetColors.fromStyle(isLight: isLight, isGlass: isGlass, accentColor: accentColor);

    // Time math
    final now = DateTime.now();
    final difference = targetDate.difference(now);
    final totalSeconds = difference.inSeconds.abs();
    final days = totalSeconds ~/ 86400;
    final hours = (totalSeconds % 86400) ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    // Progress for the radial gauge: how much of today has passed.
    // Maps current seconds-since-midnight (0–86400) onto 60 ticks.
    final secondsToday = now.hour * 3600 + now.minute * 60 + now.second;
    final activeTicks = ((secondsToday / 86400) * 60).round().clamp(0, 60);

    return Container(
      width: 400,
      height: 400,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: colors.border, width: 1.5),
        boxShadow: [
          if (!isGlass)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 8),

          // Central Circular Gauge — the hero of the widget
          RepaintBoundary(
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(230, 230),
                  painter: RadialGaugePainter(
                    activeTicks: activeTicks,
                    tickColor: colors.tick,
                    activeTickColor: colors.activeTick,
                    accentColor: colors.accent,
                  ),
                ),
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    color: colors.innerCircle,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    centerCode,
                    style: TextStyle(
                      fontFamily: 'NDot',
                      fontSize: 64,
                      color: colors.text,
                      letterSpacing: -2,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Bottom Countdown Grid
          _CountdownRow(
            days: days,
            hours: hours,
            minutes: minutes,
            seconds: seconds,
            textColor: colors.text,
            subTextColor: colors.subText,
            borderColor: colors.border,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Countdown row
// ---------------------------------------------------------------------------

class _CountdownRow extends StatelessWidget {
  final int days;
  final int hours;
  final int minutes;
  final int seconds;
  final Color textColor;
  final Color subTextColor;
  final Color borderColor;

  const _CountdownRow({
    required this.days,
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.textColor,
    required this.subTextColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _CountdownItem(value: days.toString().padLeft(3, '0'), unit: 'DAYS', valueColor: textColor, unitColor: subTextColor),
        _Divider(color: borderColor),
        _CountdownItem(value: hours.toString().padLeft(2, '0'), unit: 'HRS', valueColor: textColor, unitColor: subTextColor),
        _Divider(color: borderColor),
        _CountdownItem(value: minutes.toString().padLeft(2, '0'), unit: 'MINS', valueColor: textColor, unitColor: subTextColor),
        _Divider(color: borderColor),
        _CountdownItem(value: seconds.toString().padLeft(2, '0'), unit: 'SECS', valueColor: textColor, unitColor: subTextColor),
      ],
    );
  }
}

class _CountdownItem extends StatelessWidget {
  final String value;
  final String unit;
  final Color valueColor;
  final Color unitColor;

  const _CountdownItem({required this.value, required this.unit, required this.valueColor, required this.unitColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: TextStyle(fontFamily: 'NDot', fontSize: 28, color: valueColor)),
          const SizedBox(height: 4),
          Text(unit, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: unitColor, letterSpacing: 1.0)),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  final Color color;
  const _Divider({required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 32, width: 1, child: ColoredBox(color: color));
  }
}

// ---------------------------------------------------------------------------
// Radial Gauge Painter — progress-based (ticks reduce as days pass)
// ---------------------------------------------------------------------------

class RadialGaugePainter extends CustomPainter {
  /// Number of ticks (out of 60) that are "active" / lit.
  final int activeTicks;
  final Color tickColor;
  final Color activeTickColor;
  final Color accentColor;

  late final Paint _passivePaint;
  late final Paint _activePaint;
  late final Paint _accentDotPaint;

  RadialGaugePainter({
    required this.activeTicks,
    required this.tickColor,
    required this.activeTickColor,
    required this.accentColor,
  }) {
    _passivePaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    _activePaint = Paint()
      ..color = activeTickColor
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    _accentDotPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final outerR = size.width * 0.5;
    final innerR = outerR - 14;
    final dotR = outerR + 5;

    for (int i = 0; i < 60; i++) {
      final cosA = _cosTable[i];
      final sinA = _sinTable[i];
      final isActive = i < activeTicks;

      canvas.drawLine(
        Offset(cx + innerR * cosA, cy + innerR * sinA),
        Offset(cx + outerR * cosA, cy + outerR * sinA),
        isActive ? _activePaint : _passivePaint,
      );

      // Red accent dot at the leading edge of the active segment
      if (i == activeTicks - 1 && activeTicks > 0) {
        canvas.drawCircle(
          Offset(cx + dotR * cosA, cy + dotR * sinA),
          3.5,
          _accentDotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant RadialGaugePainter old) {
    return old.activeTicks != activeTicks ||
        old.tickColor != tickColor ||
        old.activeTickColor != activeTickColor ||
        old.accentColor != accentColor;
  }
}
