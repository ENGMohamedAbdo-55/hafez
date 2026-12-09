import 'package:flutter/material.dart';

/// Maps stored icon codePoints to compile-time constant [IconData] instances
/// so Flutter icon tree-shaking remains safe in release builds.
abstract final class CategoryIconHelper {
  static final List<IconData> availableIcons = <IconData>[
    Icons.local_laundry_service_rounded,
    Icons.devices_rounded,
    Icons.chair_rounded,
    Icons.kitchen_rounded,
    Icons.category_rounded,
    Icons.tv_rounded,
    Icons.ac_unit_rounded,
    Icons.computer_rounded,
    Icons.smartphone_rounded,
    Icons.directions_car_rounded,
    Icons.build_rounded,
    Icons.lightbulb_rounded,
    Icons.weekend_rounded,
    Icons.camera_alt_rounded,
    Icons.watch_rounded,
    Icons.headphones_rounded,
  ];

  static IconData fromCodePoint(int codePoint) {
    for (final icon in availableIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.category_rounded;
  }
}
