import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const _keyDevice = 'selected_device';
  static const _keyPackages = 'package_names';
  static const _keySearchText = 'search_text';
  static const _keyUseRegex = 'use_regex';
  static const _keyLevels = 'enabled_levels';
  static const _keyTag = 'tag_filter';
  static const _keyDarkTheme = 'dark_theme';
  static const _keyAlwaysOnTop = 'always_on_top';

  final SharedPreferences _prefs;

  SettingsService._(this._prefs);

  static Future<SettingsService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SettingsService._(prefs);
  }

  String? get selectedDevice => _prefs.getString(_keyDevice);
  Future<bool> setSelectedDevice(String? value) =>
      value != null ? _prefs.setString(_keyDevice, value) : _prefs.remove(_keyDevice);

  List<String> get packageNames {
    final s = _prefs.getString(_keyPackages);
    if (s == null || s.isEmpty) return [];
    return s.split(',').where((p) => p.isNotEmpty).toList();
  }

  Future<bool> setPackageNames(List<String> value) =>
      _prefs.setString(_keyPackages, value.join(','));

  String get searchText => _prefs.getString(_keySearchText) ?? '';
  Future<bool> setSearchText(String value) => _prefs.setString(_keySearchText, value);

  bool get useRegex => _prefs.getBool(_keyUseRegex) ?? false;
  Future<bool> setUseRegex(bool value) => _prefs.setBool(_keyUseRegex, value);

  Set<String> get enabledLevels {
    final s = _prefs.getString(_keyLevels);
    if (s == null || s.isEmpty) return {'V', 'D', 'I', 'W', 'E', 'F'};
    return s.split(',').toSet();
  }

  Future<bool> setEnabledLevels(Set<String> value) =>
      _prefs.setString(_keyLevels, value.join(','));

  String get tagFilter => _prefs.getString(_keyTag) ?? '';
  Future<bool> setTagFilter(String value) => _prefs.setString(_keyTag, value);

  bool get isDarkTheme => _prefs.getBool(_keyDarkTheme) ?? true;
  Future<bool> setDarkTheme(bool value) => _prefs.setBool(_keyDarkTheme, value);

  bool get alwaysOnTop => _prefs.getBool(_keyAlwaysOnTop) ?? false;
  Future<bool> setAlwaysOnTop(bool value) => _prefs.setBool(_keyAlwaysOnTop, value);
}
