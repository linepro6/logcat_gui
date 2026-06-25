import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/log_provider.dart';
import 'log_row.dart';

class LogList extends ConsumerStatefulWidget {
  const LogList({super.key});

  @override
  ConsumerState<LogList> createState() => _LogListState();
}

class _LogListState extends ConsumerState<LogList> {
  final _scrollController = ScrollController();
  bool _autoScroll = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.position.pixels;
      final threshold = 100.0;

      if (currentScroll < maxScroll - threshold) {
        _autoScroll = false;
      } else if (currentScroll >= maxScroll - 5) {
        _autoScroll = true;
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(filteredLogProvider);
    final selectedEntry = ref.watch(selectedLogEntryProvider);

    if (_autoScroll && entries.isNotEmpty && _scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients && _autoScroll) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    }

    return Stack(
      children: [
        ListView.builder(
          controller: _scrollController,
          itemCount: entries.length,
          itemExtent: 20,
          itemBuilder: (context, index) {
            final entry = entries[index];
            final isSelected = entry == selectedEntry;
            return LogRow(
              entry: entry,
              isSelected: isSelected,
              onTap: () {
                ref.read(selectedLogEntryProvider.notifier).state =
                    isSelected ? null : entry;
              },
            );
          },
        ),
        if (!_autoScroll)
          Positioned(
            right: 12,
            bottom: 12,
            child: FloatingActionButton.small(
              onPressed: () {
                _autoScroll = true;
                if (_scrollController.hasClients) {
                  _scrollController.animateTo(
                    _scrollController.position.maxScrollExtent,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                  );
                }
              },
              child: const Icon(Icons.arrow_downward, size: 16),
            ),
          ),
      ],
    );
  }
}
