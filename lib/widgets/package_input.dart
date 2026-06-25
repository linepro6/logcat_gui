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
      _overlayEntry?.markNeedsBuild();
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

  void _selectPackage(String pkg) {
    final current = ref.read(filterProvider).packageName;
    ref.read(filterProvider.notifier).setPackageName(
          current == pkg ? null : pkg,
        );
    _dismissOverlay();
  }

  void _showOverlay() {
    _dismissOverlay();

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
          onTap: _dismissOverlay,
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
                          width: 280,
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
                                        borderRadius: BorderRadius.circular(3)),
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
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  ),
                                )
                              else
                                Flexible(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxHeight: 280),
                                    child: _filteredPackages.isEmpty
                                        ? const Padding(
                                            padding: EdgeInsets.all(24),
                                            child: Text('No packages found',
                                                style: TextStyle(fontSize: 11)),
                                          )
                                        : ListView.builder(
                                            shrinkWrap: true,
                                            padding: EdgeInsets.zero,
                                            itemCount: _filteredPackages.length,
                                            itemBuilder: (ctx, index) {
                                              final pkg = _filteredPackages[index];
                                              final selected =
                                                  ref.watch(filterProvider).packageName == pkg;
                                              return InkWell(
                                                onTap: () => _selectPackage(pkg),
                                                child: Container(
                                                  padding: const EdgeInsets.only(
                                                      left: 12, right: 8, top: 4, bottom: 4),
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        selected
                                                            ? Icons.radio_button_checked
                                                            : Icons.radio_button_unchecked,
                                                        size: 16,
                                                        color: selected
                                                            ? Theme.of(context).colorScheme.primary
                                                            : Theme.of(context).hintColor,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Expanded(
                                                        child: Text(pkg,
                                                            style: const TextStyle(fontSize: 11)),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                  ),
                                ),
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
        width: 200,
        child: InkWell(
          onTap: _showOverlay,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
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
                  child: filter.packageName == null
                      ? Text(
                          'Package...',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).hintColor,
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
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
                              Flexible(
                                child: Text(
                                  filter.packageName!,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 2),
                              GestureDetector(
                                onTap: () {
                                  ref
                                      .read(filterProvider.notifier)
                                      .setPackageName(null);
                                },
                                child: Icon(
                                  Icons.close,
                                  size: 10,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ],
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
