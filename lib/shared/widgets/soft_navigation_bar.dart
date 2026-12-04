import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class SoftNavItem {
  const SoftNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// The platform navigation bar, docked, with a hairline above it.
class SoftNavigationBar extends StatelessWidget {
  const SoftNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<SoftNavItem> items;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.outlineSoft)),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon, fill: 1),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
