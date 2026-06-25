import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/filter_state.dart';
import '../models/log_entry.dart';
import '../services/adb_service.dart';
import '../services/log_parser.dart';
import '../services/logcat_stream.dart';
import 'filter_provider.dart';

class LogNotifier extends StateNotifier<List<LogEntry>> {
  static const int maxLines = 50000;

  LogcatStream? _currentStream;
  String? _currentSerial;
  int? _currentPid;
  Timer? _pidRefreshTimer;
  Map<int, String> _pidPackageMap = {};

  LogNotifier() : super([]);

  Map<int, String> get pidPackageMap => _pidPackageMap;

  Future<void> startLogcat(String serial, {int? pid}) async {
    if (_currentSerial == serial && _currentPid == pid && _currentStream?.isRunning == true) {
      return;
    }

    await stopLogcat();

    _currentSerial = serial;
    _currentPid = pid;

    _currentStream = LogcatStream(serial);

    _currentStream!.stream.listen(
      (raw) {
        final entry = LogParser.parse(raw);
        if (entry != null) {
          _addEntry(entry);
        }
      },
      onError: (e) {},
    );

    final pids = pid != null ? [pid] : <int>[];
    await _currentStream!.start(pids: pids);
  }

  Future<void> stopLogcat() async {
    await _currentStream?.stop();
    _currentStream = null;
    _currentSerial = null;
    _currentPid = null;
  }

  void setPaused(bool paused) {
    _currentStream?.setPaused(paused);
  }

  bool get isPaused => _currentStream?.isPaused ?? false;

  Future<void> refreshPidPackageMap() async {
    if (_currentSerial == null) return;
    _pidPackageMap = await AdbService.getPidPackageMap(_currentSerial!);
  }

  Future<void> startWithPackage(String serial, String? packageName) async {
    _pidRefreshTimer?.cancel();

    if (packageName == null || packageName.isEmpty) {
      await startLogcat(serial);
      return;
    }

    _pidRefreshTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (_currentSerial != serial) return;
      final pids = await AdbService.getPidsByPackages(serial, [packageName]);
      final pid = pids.isNotEmpty ? pids.first : null;
      if (pid != _currentPid) {
        await startLogcat(serial, pid: pid);
      }
      _pidPackageMap = await AdbService.getPidPackageMap(serial);
    });

    final pids = await AdbService.getPidsByPackages(serial, [packageName]);
    _pidPackageMap = await AdbService.getPidPackageMap(serial);
    await startLogcat(serial, pid: pids.isNotEmpty ? pids.first : null);
  }

  void _addEntry(LogEntry entry) {
    final list = List<LogEntry>.from(state);
    list.add(entry);
    if (list.length > maxLines) {
      list.removeRange(0, list.length - maxLines);
    }
    state = list;
  }

  void clear() {
    state = [];
  }

  @override
  void dispose() {
    stopLogcat();
    _pidRefreshTimer?.cancel();
    super.dispose();
  }
}

final logProvider = StateNotifierProvider<LogNotifier, List<LogEntry>>((ref) {
  return LogNotifier();
});

final filteredLogProvider = Provider<List<LogEntry>>((ref) {
  final entries = ref.watch(logProvider);
  final filter = ref.watch(filterProvider);
  return applyFilter(entries, filter);
});

List<LogEntry> applyFilter(List<LogEntry> entries, FilterState filter) {
  RegExp? regex;
  if (filter.searchText.isNotEmpty) {
    if (filter.useRegex) {
      try {
        regex = RegExp(filter.searchText, caseSensitive: false);
      } catch (_) {
        return [];
      }
    }
  }

  final tagFilter = filter.tagFilter.trim();

  return entries.where((entry) {
    if (!filter.enabledLevels.contains(entry.level)) return false;
    if (tagFilter.isNotEmpty && !entry.tag.toLowerCase().contains(tagFilter.toLowerCase())) {
      return false;
    }
    if (!filter.searchOnly && filter.searchText.isNotEmpty) {
      final searchTarget = '${entry.tag}: ${entry.message}';
      if (regex != null) {
        if (!regex.hasMatch(searchTarget)) return false;
      } else {
        if (!searchTarget.toLowerCase().contains(filter.searchText.toLowerCase())) {
          return false;
        }
      }
    }
    return true;
  }).toList();
}

final selectedLogEntryProvider = StateProvider<LogEntry?>((ref) => null);
