import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/filter_state.dart';
import '../models/log_level.dart';

class FilterNotifier extends StateNotifier<FilterState> {
  FilterNotifier() : super(const FilterState());

  void setSearchText(String text) {
    state = state.copyWith(searchText: text);
  }

  void setUseRegex(bool use) {
    state = state.copyWith(useRegex: use);
  }

  void toggleLevel(LogLevel level) {
    final levels = Set<LogLevel>.from(state.enabledLevels);
    if (levels.contains(level)) {
      levels.remove(level);
    } else {
      levels.add(level);
    }
    state = state.copyWith(enabledLevels: levels);
  }

  void setPackageName(String? pkg) {
    state = state.copyWith(packageName: pkg, clearPackage: pkg == null);
  }

  void setSearchOnly(bool value) {
    state = state.copyWith(searchOnly: value);
  }

  void setTagFilter(String tag) {
    state = state.copyWith(tagFilter: tag);
  }

  void reset() {
    state = const FilterState();
  }
}

final filterProvider =
    StateNotifierProvider<FilterNotifier, FilterState>((ref) {
  return FilterNotifier();
});
