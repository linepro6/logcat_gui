import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/settings_service.dart';

final settingsServiceProvider = Provider<SettingsService?>((ref) {
  throw UnimplementedError('Must be overridden by app initialization');
});

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

final alwaysOnTopProvider = StateProvider<bool>((ref) => false);

final showPackageColumnProvider = StateProvider<bool>((ref) => true);
