import 'package:flutter/material.dart';

enum LogLevel {
  verbose,
  debug,
  info,
  warning,
  error,
  fatal;

  String get letter {
    switch (this) {
      case LogLevel.verbose:
        return 'V';
      case LogLevel.debug:
        return 'D';
      case LogLevel.info:
        return 'I';
      case LogLevel.warning:
        return 'W';
      case LogLevel.error:
        return 'E';
      case LogLevel.fatal:
        return 'F';
    }
  }

  Color color(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    switch (this) {
      case LogLevel.verbose:
        return isDark ? Colors.grey : const Color(0xFF808080);
      case LogLevel.debug:
        return const Color(0xFF2196F3);
      case LogLevel.info:
        return const Color(0xFF4CAF50);
      case LogLevel.warning:
        return const Color(0xFFFF9800);
      case LogLevel.error:
        return const Color(0xFFF44336);
      case LogLevel.fatal:
        return const Color(0xFFD32F2F);
    }
  }

  Color backgroundColor(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    switch (this) {
      case LogLevel.verbose:
        return isDark ? const Color(0x40606060) : const Color(0x20808080);
      case LogLevel.debug:
        return const Color(0x402196F3);
      case LogLevel.info:
        return const Color(0x404CAF50);
      case LogLevel.warning:
        return const Color(0x40FF9800);
      case LogLevel.error:
        return const Color(0x40F44336);
      case LogLevel.fatal:
        return const Color(0x40D32F2F);
    }
  }

  static LogLevel? fromLetter(String letter) {
    switch (letter.toUpperCase()) {
      case 'V':
        return LogLevel.verbose;
      case 'D':
        return LogLevel.debug;
      case 'I':
        return LogLevel.info;
      case 'W':
        return LogLevel.warning;
      case 'E':
        return LogLevel.error;
      case 'F':
        return LogLevel.fatal;
      default:
        return null;
    }
  }
}
