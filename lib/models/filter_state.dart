import 'log_level.dart';

class FilterState {
  final String searchText;
  final bool useRegex;
  final bool searchOnly;
  final Set<LogLevel> enabledLevels;
  final String? packageName;
  final String tagFilter;

  const FilterState({
    this.searchText = '',
    this.useRegex = false,
    this.searchOnly = false,
    this.enabledLevels = const {
      LogLevel.verbose,
      LogLevel.debug,
      LogLevel.info,
      LogLevel.warning,
      LogLevel.error,
      LogLevel.fatal,
    },
    this.packageName,
    this.tagFilter = '',
  });

  FilterState copyWith({
    String? searchText,
    bool? useRegex,
    bool? searchOnly,
    Set<LogLevel>? enabledLevels,
    String? packageName,
    bool clearPackage = false,
    String? tagFilter,
  }) {
    return FilterState(
      searchText: searchText ?? this.searchText,
      useRegex: useRegex ?? this.useRegex,
      searchOnly: searchOnly ?? this.searchOnly,
      enabledLevels: enabledLevels ?? this.enabledLevels,
      packageName: clearPackage ? null : (packageName ?? this.packageName),
      tagFilter: tagFilter ?? this.tagFilter,
    );
  }
}
