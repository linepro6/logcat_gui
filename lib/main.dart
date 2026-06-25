import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';

import 'models/log_level.dart';
import 'providers/device_provider.dart';
import 'providers/filter_provider.dart';
import 'providers/log_provider.dart';
import 'providers/settings_provider.dart';
import 'services/adb_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';
import 'widgets/log_list.dart';
import 'widgets/status_bar.dart';
import 'widgets/toolbar.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await windowManager.ensureInitialized();
  await windowManager.setMinimumSize(const Size(1000, 600));
  await windowManager.setSize(const Size(1300, 800));
  await windowManager.setTitle('Logcat GUI');

  final settings = await SettingsService.create();

  if (settings.alwaysOnTop) {
    await windowManager.setAlwaysOnTop(true);
  }

  await windowManager.show();

  runApp(
    ProviderScope(
      overrides: [
        settingsServiceProvider.overrideWithValue(settings),
      ],
      child: const LogcatApp(),
    ),
  );
}

class LogcatApp extends ConsumerWidget {
  const LogcatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Logcat GUI',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      debugShowCheckedModeBanner: false,
      home: const LogcatHome(),
    );
  }
}

class LogcatHome extends ConsumerStatefulWidget {
  const LogcatHome({super.key});

  @override
  ConsumerState<LogcatHome> createState() => _LogcatHomeState();
}

class _LogcatHomeState extends ConsumerState<LogcatHome> {
  bool _settingsLoaded = false;
  Timer? _pidMapTimer;

  @override
  void initState() {
    super.initState();
    ref.read(deviceRefreshTimerProvider);
    _loadSettings();
    _pidMapTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      ref.read(logProvider.notifier).refreshPidPackageMap();
    });
  }

  @override
  void dispose() {
    _pidMapTimer?.cancel();
    super.dispose();
  }

  void _loadSettings() {
    if (_settingsLoaded) return;
    _settingsLoaded = true;

    final settings = ref.read(settingsServiceProvider)!;
    final isDark = settings.isDarkTheme;
    ref.read(themeModeProvider.notifier).state =
        isDark ? ThemeMode.dark : ThemeMode.light;
    ref.read(alwaysOnTopProvider.notifier).state = settings.alwaysOnTop;

    final savedDevice = settings.selectedDevice;
    if (savedDevice != null) {
      ref.read(selectedDeviceProvider.notifier).state = savedDevice;
    }

    final filterNotifier = ref.read(filterProvider.notifier);

    final savedPackage = settings.packageName;
    if (savedPackage != null && savedPackage.isNotEmpty) {
      filterNotifier.setPackageName(savedPackage);
    }

    final savedSearch = settings.searchText;
    if (savedSearch.isNotEmpty) {
      filterNotifier.setSearchText(savedSearch);
    }

    filterNotifier.setUseRegex(settings.useRegex);

    final savedTag = settings.tagFilter;
    if (savedTag.isNotEmpty) {
      filterNotifier.setTagFilter(savedTag);
    }

    final savedLevels = settings.enabledLevels;
    for (final level in LogLevel.values) {
      if (!savedLevels.contains(level.letter)) {
        filterNotifier.toggleLevel(level);
      }
    }

    final serial = ref.read(selectedDeviceProvider);
    if (serial != null) {
      ref.read(logProvider.notifier)
          .startWithPackage(serial, ref.read(filterProvider).packageName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedSerial = ref.watch(selectedDeviceProvider);
    final logNotifier = ref.read(logProvider.notifier);
    final alwaysOnTop = ref.watch(alwaysOnTopProvider);
    final showPkgCol = ref.watch(showPackageColumnProvider);
    final selectedEntry = ref.watch(selectedLogEntryProvider);
    final settings = ref.read(settingsServiceProvider)!;
    final filter = ref.watch(filterProvider);

    final hasPackageFilter = filter.packageName != null;
    final showPackageHeader = showPkgCol && !hasPackageFilter;

    ref.listen(selectedDeviceProvider, (_, serial) {
      if (serial != null) {
        final pkg = ref.read(filterProvider).packageName;
        logNotifier.startWithPackage(serial, pkg);
        settings.setSelectedDevice(serial);
        AdbService.prefetchPackages(serial);
      } else {
        logNotifier.stopLogcat();
      }
    });

    ref.listen(filterProvider, (prev, next) {
      if (selectedSerial != null &&
          (prev == null || next.packageName != prev.packageName)) {
        logNotifier.startWithPackage(selectedSerial, next.packageName);
      }
      if (prev != null) {
        if (next.packageName != prev.packageName) {
          settings.setPackageName(next.packageName);
        }
        if (next.searchText != prev.searchText) settings.setSearchText(next.searchText);
        if (next.useRegex != prev.useRegex) settings.setUseRegex(next.useRegex);
        if (next.tagFilter != prev.tagFilter) settings.setTagFilter(next.tagFilter);
        if (next.enabledLevels != prev.enabledLevels) {
          settings.setEnabledLevels(next.enabledLevels.map((l) => l.letter).toSet());
        }
      }
    });

    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                bottom: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Row(
              children: [
                const Expanded(child: Toolbar()),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildToolBtn(
                        context,
                        icon: alwaysOnTop ? Icons.push_pin : Icons.push_pin_outlined,
                        tooltip: 'Always on top',
                        highlight: alwaysOnTop,
                        onPressed: _toggleAlwaysOnTop,
                      ),
                      _buildToolBtn(
                        context,
                        icon: Icons.brightness_6,
                        tooltip: 'Toggle theme',
                        onPressed: _toggleTheme,
                      ),
                      _buildToolBtn(
                        context,
                        icon: showPkgCol ? Icons.view_column : Icons.view_column_outlined,
                        tooltip: 'Toggle package column',
                        highlight: showPkgCol,
                        onPressed: () {
                          ref.read(showPackageColumnProvider.notifier).state = !showPkgCol;
                        },
                      ),
                      const SizedBox(width: 2),
                      Container(width: 1, height: 18, color: Theme.of(context).dividerColor),
                      const SizedBox(width: 2),
                      _buildToolBtn(
                        context,
                        icon: logNotifier.isPaused ? Icons.play_arrow : Icons.pause,
                        tooltip: logNotifier.isPaused ? 'Resume' : 'Pause',
                        onPressed: () {
                          final paused = !logNotifier.isPaused;
                          logNotifier.setPaused(paused);
                          setState(() {});
                        },
                      ),
                      _buildToolBtn(
                        context,
                        icon: Icons.delete_outline,
                        tooltip: 'Clear log',
                        onPressed: () => logNotifier.clear(),
                      ),
                      _buildToolBtn(
                        context,
                        icon: Icons.save_alt,
                        tooltip: 'Export logs',
                        onPressed: () => _exportLogs(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
            child: Row(
              children: [
                const SizedBox(width: 88, child: Text('Time', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
                const SizedBox(width: 4),
                const SizedBox(width: 40, child: Text('PID', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
                const SizedBox(width: 4),
                const SizedBox(width: 40, child: Text('TID', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
                const SizedBox(width: 4),
                const SizedBox(width: 18, child: Text('Lv', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () {
                    if (filter.tagFilter.isNotEmpty) {
                      ref.read(filterProvider.notifier).setTagFilter('');
                    }
                  },
                  child: SizedBox(
                    width: 90,
                    child: Row(
                      children: [
                        const Text('Tag', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        if (filter.tagFilter.isNotEmpty)
                          GestureDetector(
                            onTap: () => ref.read(filterProvider.notifier).setTagFilter(''),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    filter.tagFilter,
                                    style: TextStyle(fontSize: 9, color: Theme.of(context).colorScheme.primary),
                                  ),
                                  const SizedBox(width: 1),
                                  Icon(Icons.close, size: 10, color: Theme.of(context).colorScheme.primary),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                if (showPackageHeader) ...[
                  const SizedBox(width: 80, child: Text('Package', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
                  const SizedBox(width: 4),
                ],
                const Expanded(child: Text('Message', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          const Divider(height: 1),
          const Expanded(child: LogList()),
          if (selectedEntry != null) ...[
            const Divider(height: 1),
            _DetailPanel(entry: selectedEntry),
          ],
          const Divider(height: 1),
          const StatusBar(),
        ],
      ),
    );
  }

  static Widget _buildToolBtn(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    bool highlight = false,
  }) {
    return IconButton(
      icon: Icon(
        icon,
        size: 15,
        color: highlight ? Theme.of(context).colorScheme.primary : null,
      ),
      onPressed: onPressed,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
    );
  }

  void _toggleAlwaysOnTop() async {
    final current = ref.read(alwaysOnTopProvider.notifier).state;
    final next = !current;
    ref.read(alwaysOnTopProvider.notifier).state = next;
    await windowManager.setAlwaysOnTop(next);
    ref.read(settingsServiceProvider)?.setAlwaysOnTop(next);
  }

  void _toggleTheme() async {
    final currentMode = ref.read(themeModeProvider);
    final isDark = currentMode == ThemeMode.dark;
    final nextMode = isDark ? ThemeMode.light : ThemeMode.dark;
    ref.read(themeModeProvider.notifier).state = nextMode;
    ref.read(settingsServiceProvider)?.setDarkTheme(!isDark);
  }

  Future<void> _exportLogs(BuildContext context) async {
    final entries = ref.read(filteredLogProvider);
    if (entries.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No logs to export')),
        );
      }
      return;
    }

    try {
      final dir = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final filePath = '${dir.path}\\logcat_export_$timestamp.txt';
      final file = File(filePath);

      final buffer = StringBuffer();
      for (final entry in entries) {
        buffer.writeln(entry.fullLine);
      }
      await file.writeAsString(buffer.toString());

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Exported ${entries.length} lines to:\n$filePath'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }
}

class _DetailPanel extends ConsumerWidget {
  final dynamic entry;

  const _DetailPanel({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final levelColor = entry.level.color(context);
    final bgColor = Theme.of(context).colorScheme.surface;

    return Container(
      color: bgColor,
      constraints: const BoxConstraints(maxHeight: 140),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            color: levelColor.withValues(alpha: 0.1),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: levelColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Text(
                    entry.level.letter,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: levelColor),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${entry.timeString}  PID:${entry.pid}  TID:${entry.tid}  ${entry.tag}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.copy, size: 14),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: entry.fullLine));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Copied', style: TextStyle(fontSize: 11)),
                        duration: Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                        width: 120,
                      ),
                    );
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  tooltip: 'Copy',
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 14),
                  onPressed: () {
                    ref.read(selectedLogEntryProvider.notifier).state = null;
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: SelectableText(
                entry.message,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
