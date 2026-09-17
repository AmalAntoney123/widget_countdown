import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'nothing_widget_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NothingCountdownApp());
}

// ---------------------------------------------------------------------------
// App Root
// ---------------------------------------------------------------------------

class NothingCountdownApp extends StatelessWidget {
  const NothingCountdownApp({super.key});

  static const _fallbackScheme = ColorScheme.dark(
    primary: Color(0xFFFF3F3F),
    secondary: Color(0xFFFF3F3F),
    surface: Color(0xFF151515),
  );

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return MaterialApp(
          title: 'Nothing Widget Config',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF070707),
            fontFamily: 'NDot',
            colorScheme: darkDynamic ?? _fallbackScheme,
            useMaterial3: true,
          ),
          home: WidgetConfiguratorPage(
            lightDynamic: lightDynamic,
            darkDynamic: darkDynamic,
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Configurator Page
// ---------------------------------------------------------------------------

class WidgetConfiguratorPage extends StatefulWidget {
  final ColorScheme? lightDynamic;
  final ColorScheme? darkDynamic;

  const WidgetConfiguratorPage({
    super.key,
    this.lightDynamic,
    this.darkDynamic,
  });

  @override
  State<WidgetConfiguratorPage> createState() => _WidgetConfiguratorPageState();
}

enum _ThemeMode { system, dark, light, glass }

class _WidgetConfiguratorPageState extends State<WidgetConfiguratorPage> {
  static const _platformChannel = MethodChannel('com.nothing.widget/service');

  DateTime _targetDateTime = DateTime(2026, 11, 19);
  _ThemeMode _themeMode = _ThemeMode.system;
  Color _accentColor = const Color(0xFFFF3F3F);
  late Timer _previewTimer;
  Timer? _debounceSync;
  bool _isSyncing = false;

  static const _accentColors = [
    Color(0xFFFF3F3F), // Nothing Red
    Color(0xFFFFFFFF), // Pure White
    Color(0xFF00E6FF), // Cyan Blue
    Color(0xFFFFB300), // Accent Yellow
  ];

  static const _datePickerTheme = ColorScheme.dark(
    primary: Color(0xFFFF3F3F),
    onPrimary: Colors.white,
    surface: Color(0xFF1C1C1E),
    onSurface: Colors.white,
  );

  @override
  void initState() {
    super.initState();
    _previewTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _loadSavedData();
  }

  @override
  void dispose() {
    _debounceSync?.cancel();
    _previewTimer.cancel();
    super.dispose();
  }

  Future<void> _loadSavedData() async {
    try {
      final savedMillis = await HomeWidget.getWidgetData<int>('target_date_millis');
      final savedTheme = await HomeWidget.getWidgetData<String>('theme_mode');
      final savedAccent = await HomeWidget.getWidgetData<int>('accent_color');
      if (mounted) {
        setState(() {
          if (savedMillis != null && savedMillis > 0) {
            _targetDateTime = DateTime.fromMillisecondsSinceEpoch(savedMillis);
          }
          if (savedTheme != null) {
            _themeMode = _ThemeMode.values.firstWhere(
              (e) => e.name == savedTheme,
              orElse: () => _ThemeMode.system,
            );
          }
          if (savedAccent != null) {
            _accentColor = Color(savedAccent);
          }
        });
      }
    } catch (_) {}
    _syncToWidget(showFeedback: false);
  }

  void _triggerLiveSync() {
    _debounceSync?.cancel();
    _debounceSync = Timer(const Duration(milliseconds: 250), () {
      _syncToWidget(showFeedback: false);
    });
  }

  // -- Helpers ---------------------------------------------------------------

  bool get _isLight => _themeMode == _ThemeMode.light;
  bool get _isGlass => _themeMode == _ThemeMode.glass;
  bool get _isDynamic => _themeMode == _ThemeMode.system;

  ColorScheme? get _dynamicScheme => _isLight ? widget.lightDynamic : widget.darkDynamic;

  NothingWidgetUI _buildWidgetUI() {
    return NothingWidgetUI(
      targetDate: _targetDateTime,
      centerCode: 'VI',
      currentSecond: DateTime.now().second,
      isLight: _isLight,
      isGlass: _isGlass,
      isDynamic: _isDynamic,
      dynamicColorScheme: _dynamicScheme,
      accentColor: _accentColor,
      countdownStartDate: DateTime.now(),
    );
  }

  // -- Date/Time Pickers -----------------------------------------------------

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDateTime.isBefore(DateTime.now()) ? DateTime.now() : _targetDateTime,
      firstDate: DateTime(2010),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(colorScheme: _datePickerTheme),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _targetDateTime = DateTime(picked.year, picked.month, picked.day,
            _targetDateTime.hour, _targetDateTime.minute);
      });
      _triggerLiveSync();
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_targetDateTime),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(colorScheme: _datePickerTheme),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _targetDateTime = DateTime(_targetDateTime.year, _targetDateTime.month,
            _targetDateTime.day, picked.hour, picked.minute);
      });
      _triggerLiveSync();
    }
  }

  // -- Widget Sync -----------------------------------------------------------

  Future<void> _syncToWidget({bool showFeedback = false}) async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final widgetToRender = Material(
        type: MaterialType.transparency,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: _buildWidgetUI(),
        ),
      );

      await HomeWidget.saveWidgetData<int>('target_date_millis', _targetDateTime.millisecondsSinceEpoch);
      await HomeWidget.saveWidgetData<String>('theme_mode', _themeMode.name);
      await HomeWidget.saveWidgetData<int>('accent_color', _accentColor.toARGB32());
      await HomeWidget.saveWidgetData<String>('center_code', 'VI');

      await HomeWidget.renderFlutterWidget(
        widgetToRender,
        key: 'widget_image',
        logicalSize: const Size(400, 400),
        pixelRatio: 2.0,
      );

      await HomeWidget.updateWidget(name: 'NothingWidgetProvider');

      // Start the native real-time foreground service
      try {
        await _platformChannel.invokeMethod('startWidgetService');
      } catch (_) {}

      if (showFeedback && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('WIDGET SYNCED IN REAL-TIME',
              style: TextStyle(fontFamily: 'NDot', color: Colors.white, letterSpacing: 1.0)),
          backgroundColor: Colors.black87,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ));
      }
    } catch (e) {
      if (showFeedback && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('SYNC FAILED: $e', style: const TextStyle(fontFamily: 'NDot')),
          backgroundColor: const Color(0xFFFF3F3F),
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      _isSyncing = false;
    }
  }

  // -- Build -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            const _AppBar(),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const _SectionLabel('LIVE PREVIEW'),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF00E676),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x6600E676),
                                    blurRadius: 6,
                                    spreadRadius: 2,
                                  )
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'REAL-TIME SYNC',
                              style: TextStyle(
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00E676),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Live Preview
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF151515),
                          borderRadius: BorderRadius.circular(40),
                          border: Border.all(color: const Color(0x1BFFFFFF)),
                        ),
                        child: _buildWidgetUI(),
                      ),
                    ),

                    const SizedBox(height: 24),
                    const _SectionLabel('CONFIGURATOR'),
                    const SizedBox(height: 12),

                    // Config form
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF121212),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0x0FFFFFFF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDateTimeRow(),
                          const SizedBox(height: 20),
                          _buildThemeRow(),
                          if (!_isDynamic) ...[
                            const SizedBox(height: 20),
                            _buildAccentColorRow(),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Sync Button & Status
                    ElevatedButton.icon(
                      onPressed: () => _syncToWidget(showFeedback: true),
                      icon: const Icon(Icons.sync, size: 18),
                      label: const Text('FORCE SYNC NOW',
                          style: TextStyle(fontSize: 15, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF3F3F),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Center(
                      child: Text(
                        'Changes are saved & synced in real-time automatically.',
                        style: TextStyle(fontSize: 11, color: Color(0x66FFFFFF), fontStyle: FontStyle.italic),
                      ),
                    ),
                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -- Config Sub-builders ---------------------------------------------------

  Widget _buildDateTimeRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('TARGET DATE'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ConfigTile(
                onTap: _selectDate,
                text: '${_targetDateTime.day.toString().padLeft(2, '0')}/${_targetDateTime.month.toString().padLeft(2, '0')}/${_targetDateTime.year}',
                icon: Icons.calendar_today,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ConfigTile(
                onTap: _selectTime,
                text: '${_targetDateTime.hour.toString().padLeft(2, '0')}:${_targetDateTime.minute.toString().padLeft(2, '0')}',
                icon: Icons.access_time,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildThemeRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('THEME STYLE'),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final entry in _ThemeMode.values) ...[
              if (entry != _ThemeMode.values.first) const SizedBox(width: 6),
              Expanded(
                child: _ThemeButton(
                  label: entry.name.toUpperCase(),
                  isSelected: _themeMode == entry,
                  onTap: () {
                    setState(() => _themeMode = entry);
                    _triggerLiveSync();
                  },
                ),
              ),
            ],
          ],
        ),
        if (_isDynamic) ...[
          const SizedBox(height: 8),
          const Text(
            'Using your Android device\u2019s wallpaper palette theme.',
            style: TextStyle(fontSize: 9, color: Color(0x66FFFFFF), fontStyle: FontStyle.italic),
          ),
        ],
      ],
    );
  }

  Widget _buildAccentColorRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('ACCENT COLOR'),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final color in _accentColors)
              GestureDetector(
                onTap: () {
                  setState(() => _accentColor = color);
                  _triggerLiveSync();
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _accentColor == color ? Colors.white : Colors.transparent,
                      width: 2.5,
                    ),
                    boxShadow: [
                      if (_accentColor == color)
                        BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8, spreadRadius: 1),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Reusable small widgets (const-constructible where possible)
// ---------------------------------------------------------------------------

class _AppBar extends StatelessWidget {
  const _AppBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('NOTHING', style: TextStyle(fontSize: 24, letterSpacing: 3.0, fontWeight: FontWeight.bold)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0x33FFFFFF)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('WIDGET V1',
                style: TextStyle(fontSize: 10, letterSpacing: 1.0, color: Color(0x99FFFFFF))),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(text, style: const TextStyle(fontSize: 12, color: Color(0x99FFFFFF), letterSpacing: 1.5)),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 10, color: Color(0x66FFFFFF), letterSpacing: 1.0));
  }
}

class _ConfigTile extends StatelessWidget {
  final VoidCallback onTap;
  final String text;
  final IconData icon;

  const _ConfigTile({required this.onTap, required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(text, style: const TextStyle(fontSize: 14, color: Colors.white)),
            Icon(icon, size: 16, color: const Color(0x99FFFFFF)),
          ],
        ),
      ),
    );
  }
}

class _ThemeButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeButton({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1C1C1E) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? const Color(0xFFFF3F3F) : Colors.transparent),
        ),
        child: Center(child: Text(label, style: const TextStyle(fontSize: 11, color: Colors.white))),
      ),
    );
  }
}
