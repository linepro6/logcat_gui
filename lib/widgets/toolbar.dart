import 'package:flutter/material.dart';
import 'device_selector.dart';
import 'package_input.dart';
import 'filter_bar.dart';

class Toolbar extends StatelessWidget {
  const Toolbar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: const [
          DeviceSelector(),
          SizedBox(width: 4),
          PackageInput(),
          SizedBox(width: 4),
          FilterBar(),
        ],
      ),
    );
  }
}
