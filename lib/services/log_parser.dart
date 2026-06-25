import '../models/log_entry.dart';
import '../models/log_level.dart';

class LogParser {
  // Формат threadtime: MM-DD HH:MM:SS.mmm  PID  TID  L TAG: message
  static final _lineRegex = RegExp(
    r'^(\d{2}-\d{2})\s+(\d{2}:\d{2}:\d{2}\.\d{3})\s+(\d+)\s+(\d+)\s+([VDIWEF])\s+(\S+?)\s*:\s*(.*)$',
  );

  static LogEntry? parse(String line) {
    final match = _lineRegex.firstMatch(line);
    if (match == null) return null;
    try {
      final datePart = match.group(1)!; // MM-DD
      final timePart = match.group(2)!; // HH:MM:SS.mmm
      final pid = int.parse(match.group(3)!);
      final tid = int.parse(match.group(4)!);
      final level = LogLevel.fromLetter(match.group(5)!);
      final tag = match.group(6)!;
      final message = match.group(7) ?? '';

      if (level == null) return null;

      final now = DateTime.now();
      final month = int.parse(datePart.substring(0, 2));
      final day = int.parse(datePart.substring(3, 5));
      final hour = int.parse(timePart.substring(0, 2));
      final minute = int.parse(timePart.substring(3, 5));
      final second = int.parse(timePart.substring(6, 8));
      final millisecond = int.parse(timePart.substring(9, 12));

      final timestamp = DateTime(now.year, month, day, hour, minute, second, millisecond);

      return LogEntry(
        timestamp: timestamp,
        pid: pid,
        tid: tid,
        level: level,
        tag: tag,
        message: message,
      );
    } catch (e) {
      return null;
    }
  }
}
