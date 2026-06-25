import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/filter_state.dart';
import '../models/log_entry.dart';
import '../providers/filter_provider.dart';
import '../providers/log_provider.dart';
import '../providers/settings_provider.dart';

class LogRow extends ConsumerWidget {
  final LogEntry entry;
  final bool isSelected;
  final VoidCallback onTap;

  const LogRow({
    super.key,
    required this.entry,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(filterProvider);
    final showPkgCol = ref.watch(showPackageColumnProvider);
    final textStyle = Theme.of(context).textTheme.bodySmall!;
    final dimStyle = textStyle.copyWith(color: Theme.of(context).hintColor);
    final levelColor = entry.level.color(context);
    final levelBg = entry.level.backgroundColor(context);
    final selectedColor = Theme.of(context).colorScheme.primary.withValues(alpha: 0.12);

    final pidMap = ref.read(logProvider.notifier).pidPackageMap;
    final packageName = pidMap[entry.pid] ?? '';
    final hasPackageFilter = filter.packageName != null;

    // 选中包名时自动隐藏，或手动关闭
    final showPackage = showPkgCol && !hasPackageFilter;

    return GestureDetector(
      onTap: onTap,
      onSecondaryTapUp: (details) {
        _showContextMenu(context, details.globalPosition, ref);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        color: isSelected ? selectedColor : null,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 88,
              child: Text(entry.timeString, style: dimStyle),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 40,
              child: Text(entry.pid.toString(), style: textStyle),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 40,
              child: Text(entry.tid.toString(), style: textStyle),
            ),
            const SizedBox(width: 4),
            Container(
              width: 18,
              height: 16,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: levelBg,
                borderRadius: BorderRadius.circular(2),
              ),
              child: Text(
                entry.level.letter,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: levelColor,
                  height: 1,
                ),
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () {
                ref.read(filterProvider.notifier).setTagFilter(entry.tag);
              },
              child: SizedBox(
                width: 90,
                child: _buildTagText(context, entry, filter),
              ),
            ),
            const SizedBox(width: 4),
            if (showPackage) ...[
              SizedBox(
                width: 80,
                child: Text(
                  packageName,
                  style: dimStyle,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: _buildMessageText(context, entry, filter),
            ),
          ],
        ),
      ),
    );
  }

  void _showContextMenu(BuildContext context, Offset position, WidgetRef ref) {
    late BuildContext capturedContext;
    capturedContext = context;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(position.dx, position.dy, position.dx + 1, position.dy + 1),
      items: [
        const PopupMenuItem(value: 'copy', child: Text('Copy line', style: TextStyle(fontSize: 12))),
        PopupMenuItem(
          value: 'filter_tag',
          child: Text("Filter by tag '${entry.tag}'", style: const TextStyle(fontSize: 12)),
        ),
      ],
    ).then((value) {
      if (value == 'copy') {
        Clipboard.setData(ClipboardData(text: entry.fullLine));
        if (capturedContext.mounted) {
          _showCopySnackBar(capturedContext);
        }
      } else if (value == 'filter_tag') {
        ref.read(filterProvider.notifier).setTagFilter(entry.tag);
      }
    });
  }

  void _showCopySnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard', style: TextStyle(fontSize: 11)),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        width: 180,
      ),
    );
  }

  Widget _buildTagText(BuildContext context, LogEntry entry, FilterState filter) {
    final levelColor = entry.level.color(context);

    return Tooltip(
      message: 'Click to filter by this tag',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: levelColor.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
        ),
        child: filter.searchText.isEmpty
            ? Text(
                entry.tag,
                style: TextStyle(fontSize: 12, color: levelColor),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              )
            : _buildHighlightedText(context, entry.tag, filter, baseColor: levelColor),
      ),
    );
  }

  Widget _buildMessageText(BuildContext context, LogEntry entry, FilterState filter) {
    final textStyle = Theme.of(context).textTheme.bodySmall!;

    if (filter.searchText.isEmpty) {
      return Text(
        entry.message,
        style: textStyle,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      );
    }

    return _buildHighlightedText(context, entry.message, filter, baseColor: textStyle.color);
  }

  Widget _buildHighlightedText(
    BuildContext context,
    String text,
    FilterState filter, {
    Color? baseColor,
  }) {
    final highlightColor = Colors.yellow.withValues(alpha: 0.7);
    const matchColor = Colors.black;

    if (filter.useRegex) {
      try {
        final regex = RegExp(filter.searchText, caseSensitive: false);
        final matches = regex.allMatches(text).toList();
        if (matches.isEmpty) {
          return Text(text, style: TextStyle(fontSize: 12, color: baseColor), overflow: TextOverflow.ellipsis);
        }

        final spans = <TextSpan>[];
        int lastEnd = 0;
        for (final match in matches) {
          if (match.start > lastEnd) {
            spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
          }
          spans.add(TextSpan(
            text: text.substring(match.start, match.end),
            style: TextStyle(backgroundColor: highlightColor, color: matchColor, fontSize: 12),
          ));
          lastEnd = match.end;
        }
        if (lastEnd < text.length) {
          spans.add(TextSpan(text: text.substring(lastEnd)));
        }
        return RichText(
          text: TextSpan(style: TextStyle(fontSize: 12, color: baseColor), children: spans),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        );
      } catch (_) {
        return Text(text, style: TextStyle(fontSize: 12, color: baseColor), overflow: TextOverflow.ellipsis);
      }
    }

    final lowerText = text.toLowerCase();
    final lowerSearch = filter.searchText.toLowerCase();
    final index = lowerText.indexOf(lowerSearch);
    if (index == -1) {
      return Text(text, style: TextStyle(fontSize: 12, color: baseColor), overflow: TextOverflow.ellipsis);
    }

    final spans = <TextSpan>[];
    if (index > 0) {
      spans.add(TextSpan(text: text.substring(0, index)));
    }
    spans.add(TextSpan(
      text: text.substring(index, index + filter.searchText.length),
      style: TextStyle(backgroundColor: highlightColor, color: matchColor, fontSize: 12),
    ));
    if (index + filter.searchText.length < text.length) {
      spans.add(TextSpan(text: text.substring(index + filter.searchText.length)));
    }

    return RichText(
      text: TextSpan(style: TextStyle(fontSize: 12, color: baseColor), children: spans),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
  }
}
