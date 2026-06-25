import 'log_level.dart';

class FilterState {
  final String searchText;
  final bool useRegex;
  final Set<LogLevel> enabledLevels;
  final List<String> packageNames;
  final String tagFilter;

  const FilterState({
    this.searchText = '',
    this.useRegex = false,
    this.enabledLevels = const {
      LogLevel.verbose,
      LogLevel.debug,
      LogLevel.info,
      LogLevel.warning,
      LogLevel.error,
      LogLevel.fatal,
    },
    this.packageNames = const [],
    this.tagFilter = '',
  });

  FilterState copyWith({
    String? searchText,
    bool? useRegex,
    Set<LogLevel>? enabledLevels,
    List<String>? packageNames,
    String? tagFilter,
  }) {
    return FilterState(
      searchText: searchText ?? this.searchText,
      useRegex: useRegex ?? this.useRegex,
      enabledLevels: enabledLevels ?? this.enabledLevels,
      packageNames: packageNames ?? this.packageNames,
      tagFilter: tagFilter ?? this.tagFilter,
    );
  }
}
