class DeviceInfo {
  final String serial;
  final String model;
  final String state;

  const DeviceInfo({
    required this.serial,
    required this.model,
    required this.state,
  });

  bool get isOnline => state == 'device';

  String get displayName {
    if (model.isNotEmpty && model != 'unknown') {
      return '$model ($serial)';
    }
    return serial;
  }
}
