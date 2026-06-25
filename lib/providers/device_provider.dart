import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/device_info.dart';
import '../services/adb_service.dart';

final deviceListProvider =
    FutureProvider.autoDispose<List<DeviceInfo>>((ref) async {
  return AdbService.listDevices();
});

final selectedDeviceProvider = StateProvider<String?>((ref) => null);

final deviceRefreshTimerProvider =
    Provider.autoDispose<Timer?>((ref) {
  final timer = Timer.periodic(const Duration(seconds: 2), (_) {
    ref.invalidate(deviceListProvider);
  });
  ref.onDispose(() => timer.cancel());
  return timer;
});
