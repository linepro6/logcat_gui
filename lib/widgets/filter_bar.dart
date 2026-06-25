import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/log_level.dart';
import '../providers/filter_provider.dart';

class FilterBar extends ConsumerStatefulWidget {
  const FilterBar({super.key});

  @override
  ConsumerState<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends ConsumerState<FilterBar> {
  late final TextEditingController _searchController;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(filterProvider).searchText,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(filterProvider);

    if (!_syncing && _searchController.text != filter.searchText) {
      final pos = _searchController.selection.baseOffset;
      _searchController.text = filter.searchText;
      if (pos >= 0 && pos <= filter.searchText.length) {
        _searchController.selection = TextSelection.collapsed(offset: pos);
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...LogLevel.values.map((level) {
          final isSelected = filter.enabledLevels.contains(level);
          return Padding(
            padding: const EdgeInsets.only(right: 2),
            child: InkWell(
              onTap: () => ref.read(filterProvider.notifier).toggleLevel(level),
              borderRadius: BorderRadius.circular(3),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: isSelected
                      ? level.backgroundColor(context)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(
                    color: isSelected
                        ? level.color(context)
                        : Theme.of(context).dividerColor,
                  ),
                ),
                child: Text(
                  level.letter,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? level.color(context) : Theme.of(context).hintColor,
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(width: 8),
        SizedBox(
          width: 200,
          child: TextField(
            controller: _searchController,
            style: const TextStyle(fontSize: 11),
            decoration: InputDecoration(
              hintText: filter.useRegex ? 'Regex...' : 'Search...',
              prefixIcon: const Icon(Icons.search, size: 14),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () {
                      ref.read(filterProvider.notifier).setSearchOnly(!filter.searchOnly);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      margin: const EdgeInsets.only(right: 2),
                      decoration: BoxDecoration(
                        color: filter.searchOnly
                            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Icon(
                        filter.searchOnly ? Icons.visibility : Icons.visibility_off,
                        size: 12,
                        color: filter.searchOnly
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).hintColor,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      ref.read(filterProvider.notifier).setUseRegex(!filter.useRegex);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: filter.useRegex
                            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        '.*',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: filter.useRegex
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).hintColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            onChanged: (value) {
              _syncing = true;
              ref.read(filterProvider.notifier).setSearchText(value);
              _syncing = false;
            },
          ),
        ),
      ],
    );
  }
}
