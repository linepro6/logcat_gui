import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/device_provider.dart';

class DeviceSelector extends ConsumerWidget {
  const DeviceSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devicesAsync = ref.watch(deviceListProvider);
    final selectedSerial = ref.watch(selectedDeviceProvider);

    return devicesAsync.when(
      data: (devices) {
        final onlineDevices = devices.where((d) => d.isOnline).toList();
        if (onlineDevices.isEmpty) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.phone_android, size: 14, color: Colors.red),
                SizedBox(width: 4),
                Text('No devices', style: TextStyle(fontSize: 11, color: Colors.red)),
              ],
            ),
          );
        }

        final selectedDevice = onlineDevices.firstWhere(
          (d) => d.serial == selectedSerial,
          orElse: () => onlineDevices.first,
        );

        if (selectedSerial == null && onlineDevices.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref.read(selectedDeviceProvider.notifier).state = onlineDevices.first.serial;
          });
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.phone_android, size: 14),
            const SizedBox(width: 4),
            SizedBox(
              width: 200,
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedDevice.serial,
                  isDense: true,
                  style: Theme.of(context).textTheme.bodySmall,
                  items: onlineDevices.map((d) {
                    return DropdownMenuItem(
                      value: d.serial,
                      child: Text(d.displayName, style: const TextStyle(fontSize: 11)),
                    );
                  }).toList(),
                  onChanged: (serial) {
                    if (serial != null) {
                      ref.read(selectedDeviceProvider.notifier).state = serial;
                    }
                  },
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh, size: 14),
              onPressed: () => ref.invalidate(deviceListProvider),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            ),
          ],
        );
      },
      loading: () => const SizedBox(
        width: 200,
        child: Row(
          children: [
            SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5)),
            SizedBox(width: 8),
            Text('Scanning...', style: TextStyle(fontSize: 11)),
          ],
        ),
      ),
      error: (e, _) => const Text('Error', style: TextStyle(fontSize: 11, color: Colors.red)),
    );
  }
}
