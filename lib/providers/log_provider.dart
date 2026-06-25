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
  List<int> _currentPids = [];
  Timer? _pidRefreshTimer;
  Map<int, String> _pidPackageMap = {};

  LogNotifier() : super([]);

  Map<int, String> get pidPackageMap => _pidPackageMap;

  Future<void> startLogcat(String serial, {List<int> pids = const []}) async {
    final sameSerial = _currentSerial == serial;
    final samePids = _listEquals(_currentPids, pids);

    if (sameSerial && samePids && _currentStream?.isRunning == true) {
      return;
    }

    await stopLogcat();

    _currentSerial = serial;
    _currentPids = pids;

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

    await _currentStream!.start(pids: pids);
  }

  Future<void> stopLogcat() async {
    _pidRefreshTimer?.cancel();
    _pidRefreshTimer = null;
    await _currentStream?.stop();
    _currentStream = null;
    _currentSerial = null;
    _currentPids = [];
  }

  void setPaused(bool paused) {
    _currentStream?.setPaused(paused);
  }

  bool get isPaused => _currentStream?.isPaused ?? false;

  Future<void> refreshPidPackageMap() async {
    if (_currentSerial == null) return;
    _pidPackageMap = await AdbService.getPidPackageMap(_currentSerial!);
  }

  Future<void> startWithPackages(String serial, List<String> packageNames) async {
    _pidRefreshTimer?.cancel();

    if (packageNames.isEmpty) {
      await startLogcat(serial);
      return;
    }

    _pidRefreshTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (_currentSerial != serial) return;
      final pids = await AdbService.getPidsByPackages(serial, packageNames);
      if (!_listEquals(pids, _currentPids)) {
        await startLogcat(serial, pids: pids);
      }
      _pidPackageMap = await AdbService.getPidPackageMap(serial);
    });

    final pids = await AdbService.getPidsByPackages(serial, packageNames);
    _pidPackageMap = await AdbService.getPidPackageMap(serial);
    await startLogcat(serial, pids: pids);
  }

  bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    final sa = a.toSet();
    final sb = b.toSet();
    return sa.length == sb.length && sa.containsAll(sb);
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
    if (filter.searchText.isNotEmpty) {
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
