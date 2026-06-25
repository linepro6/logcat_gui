import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/device_provider.dart';
import '../providers/filter_provider.dart';
import '../services/adb_service.dart';

class PackageInput extends ConsumerStatefulWidget {
  const PackageInput({super.key});

  @override
  ConsumerState<PackageInput> createState() => _PackageInputState();
}

class _PackageInputState extends ConsumerState<PackageInput> {
  List<String> _allPackages = [];
  List<String> _filteredPackages = [];
  Set<String> _tempSelected = {};
  bool _loading = false;
  final _searchController = TextEditingController();
  final _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;

  @override
  void dispose() {
    _dismissOverlay();
    _searchController.dispose();
    super.dispose();
  }

  void _dismissOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _cancelOverlay() {
    _dismissOverlay();
  }

  void _confirmOverlay() {
    ref.read(filterProvider.notifier).setPackages(_tempSelected.toList());
    _dismissOverlay();
  }

  Future<void> _fetchPackages() async {
    final serial = ref.read(selectedDeviceProvider);
    if (serial == null) return;
    if (_allPackages.isNotEmpty) return;

    setState(() => _loading = true);

    final pkgs = await AdbService.listPackages(serial);
    if (mounted) {
      setState(() {
        _allPackages = pkgs;
        _filteredPackages = pkgs;
        _loading = false;
      });
    }
  }

  void _filterPackages(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredPackages = _allPackages;
      } else {
        _filteredPackages = _allPackages
            .where((p) => p.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
    _overlayEntry?.markNeedsBuild();
  }

  void _toggleTempPackage(String pkg) {
    setState(() {
      if (_tempSelected.contains(pkg)) {
        _tempSelected.remove(pkg);
      } else {
        _tempSelected.add(pkg);
      }
    });
    _overlayEntry?.markNeedsBuild();
  }

  void _showOverlay() {
    _dismissOverlay();

    _tempSelected = Set<String>.from(ref.read(filterProvider).packageNames);
    _searchController.clear();
    _filteredPackages = _allPackages;

    if (_allPackages.isEmpty) {
      _fetchPackages();
    }

    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (ctx) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _cancelOverlay,
          child: Container(
            color: Colors.transparent,
            child: Stack(
              children: [
                Positioned(
                  child: CompositedTransformFollower(
                    link: _layerLink,
                    showWhenUnlinked: false,
                    offset: const Offset(0, 36),
                    child: GestureDetector(
                      onTap: () {},
                      child: Material(
                        elevation: 8,
                        borderRadius: BorderRadius.circular(4),
                        color: Theme.of(context).colorScheme.surface,
                        child: SizedBox(
                          width: 300,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(6),
                                child: TextField(
                                  autofocus: true,
                                  controller: _searchController,
                                  style: const TextStyle(fontSize: 11),
                                  decoration: InputDecoration(
                                    hintText: 'Filter packages...',
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(3)),
                                  ),
                                  onChanged: _filterPackages,
                                ),
                              ),
                              if (_loading)
                                const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    ),
                                  ),
                                )
                              else ...[
                                Flexible(
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxHeight: 260),
                                    child: _filteredPackages.isEmpty
                                        ? const Padding(
                                            padding: EdgeInsets.all(24),
                                            child: Text('No packages found',
                                                style:
                                                    TextStyle(fontSize: 11)),
                                          )
                                        : ListView.builder(
                                            shrinkWrap: true,
                                            padding: EdgeInsets.zero,
                                            itemCount:
                                                _filteredPackages.length,
                                            itemBuilder: (ctx, index) {
                                              final pkg =
                                                  _filteredPackages[index];
                                              final checked =
                                                  _tempSelected.contains(pkg);
                                              return InkWell(
                                                onTap: () =>
                                                    _toggleTempPackage(pkg),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          left: 12,
                                                          right: 8,
                                                          top: 4,
                                                          bottom: 4),
                                                  child: Row(
                                                    children: [
                                                      SizedBox(
                                                        width: 16,
                                                        height: 16,
                                                        child: Checkbox(
                                                          value: checked,
                                                          onChanged: (_) =>
                                                              _toggleTempPackage(
                                                                  pkg),
                                                          materialTapTargetSize:
                                                              MaterialTapTargetSize
                                                                  .shrinkWrap,
                                                          visualDensity:
                                                              VisualDensity
                                                                  .compact,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Expanded(
                                                        child: Text(pkg,
                                                            style: const TextStyle(
                                                                fontSize: 11)),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                  ),
                                ),
                                const Divider(height: 1),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton(
                                        onPressed: _cancelOverlay,
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 2),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: const Text('Cancel',
                                            style: TextStyle(fontSize: 11)),
                                      ),
                                      const SizedBox(width: 8),
                                      TextButton(
                                        onPressed: _confirmOverlay,
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 2),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: const Text('OK',
                                            style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    overlay.insert(_overlayEntry!);
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(filterProvider);

    return CompositedTransformTarget(
      link: _layerLink,
      child: SizedBox(
        width: 220,
        child: InkWell(
          onTap: _showOverlay,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Theme.of(context).dividerColor),
              color: Theme.of(context).inputDecorationTheme.fillColor,
            ),
            child: Row(
              children: [
                if (_loading)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 1.5),
                  )
                else
                  const Icon(Icons.android, size: 14),
                const SizedBox(width: 4),
                Expanded(
                  child: filter.packageNames.isEmpty
                      ? Text(
                          'Packages...',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).hintColor,
                          ),
                        )
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: filter.packageNames.map((pkg) {
                              return Container(
                                margin: const EdgeInsets.only(right: 4),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      pkg,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    GestureDetector(
                                      onTap: () {
                                        ref
                                            .read(filterProvider.notifier)
                                            .togglePackage(pkg);
                                      },
                                      child: Icon(
                                        Icons.close,
                                        size: 10,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                ),
                const Icon(Icons.arrow_drop_down, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
