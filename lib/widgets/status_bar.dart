import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/device_provider.dart';
import '../providers/log_provider.dart';
import '../providers/filter_provider.dart';

class StatusBar extends ConsumerWidget {
  const StatusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalEntries = ref.watch(logProvider);
    final filteredEntries = ref.watch(filteredLogProvider);
    final devicesAsync = ref.watch(deviceListProvider);
    final filter = ref.watch(filterProvider);

    final deviceStatus = devicesAsync.when(
      data: (devices) {
        final online = devices.where((d) => d.isOnline).length;
        return '$online device${online != 1 ? 's' : ''} online';
      },
      loading: () => 'Scanning...',
      error: (_, _) => 'Error',
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          Text(
            'All: ${totalEntries.length}',
            style: const TextStyle(fontSize: 11),
          ),
          const SizedBox(width: 12),
          Text(
            'Filtered: ${filteredEntries.length}',
            style: const TextStyle(fontSize: 11),
          ),
          if (filter.packageNames.isNotEmpty) ...[
            const SizedBox(width: 12),
            Text(
              'Packages: ${filter.packageNames.join(", ")}',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.primary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const Spacer(),
          Text(deviceStatus, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}
