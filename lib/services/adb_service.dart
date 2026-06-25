import 'dart:io';
import '../models/device_info.dart';

class AdbService {
  static final Map<String, List<String>> _packageCache = {};

  static void clearCache() {
    _packageCache.clear();
  }

  static void clearCacheForDevice(String serial) {
    _packageCache.remove(serial);
  }

  static Future<List<DeviceInfo>> listDevices() async {
    try {
      final result = await Process.run('adb', ['devices', '-l']);
      final output = result.stdout.toString();
      final lines = output.split('\n');
      final devices = <DeviceInfo>[];
      for (int i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;
        final parts = line.split(RegExp(r'\s+'));
        if (parts.length < 2) continue;
        final serial = parts[0];
        final state = parts[1];
        String model = '';
        for (final part in parts.skip(2)) {
          if (part.startsWith('model:')) {
            model = part.substring(6);
          }
        }
        devices.add(DeviceInfo(serial: serial, model: model, state: state));
      }
      return devices;
    } catch (e) {
      return [];
    }
  }

  static Future<List<String>> listPackages(String serial) async {
    if (_packageCache.containsKey(serial)) {
      return _packageCache[serial]!;
    }
    try {
      final result = await Process.run(
        'adb', ['-s', serial, 'shell', 'pm', 'list', 'packages', '-3'],
      );
      var output = result.stdout.toString();
      var pkgs = output
          .split('\n')
          .where((line) => line.startsWith('package:'))
          .map((line) => line.substring(8).trim())
          .where((pkg) => pkg.isNotEmpty)
          .toList();

      if (pkgs.isEmpty) {
        // fallback: try without -3 if device doesn't support it
        final result2 = await Process.run(
          'adb', ['-s', serial, 'shell', 'pm', 'list', 'packages'],
        );
        output = result2.stdout.toString();
        pkgs = output
            .split('\n')
            .where((line) => line.startsWith('package:'))
            .map((line) => line.substring(8).trim())
            .where((pkg) => pkg.isNotEmpty)
            .toList();
      }

      pkgs.sort();
      _packageCache[serial] = pkgs;
      return pkgs;
    } catch (e) {
      return [];
    }
  }

  static Future<void> prefetchPackages(String serial) async {
    if (!_packageCache.containsKey(serial)) {
      await listPackages(serial);
    }
  }

  static Future<List<int>> getPidsByPackages(
    String serial,
    List<String> packageNames,
  ) async {
    if (packageNames.isEmpty) return [];
    final pids = <int>[];
    try {
      final result = await Process.run(
        'adb', ['-s', serial, 'shell', 'ps', '-A', '-o', 'PID,NAME'],
      );
      final output = result.stdout.toString();
      for (final line in output.split('\n')) {
        final parts = line.trim().split(RegExp(r'\s+'));
        if (parts.length < 2) continue;
        final pid = int.tryParse(parts[0]);
        final name = parts[1];
        if (pid != null && packageNames.contains(name)) {
          pids.add(pid);
        }
      }
    } catch (e) {
      // fallback: try pidof
      for (final pkg in packageNames) {
        try {
          final result = await Process.run(
            'adb', ['-s', serial, 'shell', 'pidof', pkg],
          );
          final out = result.stdout.toString().trim();
          if (out.isNotEmpty && !out.contains('not found')) {
            final ids = out.split(RegExp(r'\s+'));
            for (final id in ids) {
              final p = int.tryParse(id);
              if (p != null) pids.add(p);
            }
          }
        } catch (_) {}
      }
    }
    return pids;
  }

  static Future<Map<int, String>> getPidPackageMap(String serial) async {
    final map = <int, String>{};
    try {
      final result = await Process.run(
        'adb', ['-s', serial, 'shell', 'ps', '-A', '-o', 'PID,NAME'],
      );
      final output = result.stdout.toString();
      for (final line in output.split('\n')) {
        final parts = line.trim().split(RegExp(r'\s+'));
        if (parts.length < 2) continue;
        final pid = int.tryParse(parts[0]);
        final name = parts[1];
        if (pid != null && !name.startsWith('[')) {
          map[pid] = name;
        }
      }
    } catch (_) {}
    return map;
  }
}
