import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';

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

/// A floating pill: two tabs, the writing button, two tabs.
class SoftNavigationBar extends StatelessWidget {
  const SoftNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onWrite,
    required this.items,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onWrite;
  final List<SoftNavItem> items;

  @override
  Widget build(BuildContext context) {
    Widget tab(int index) {
      final item = items[index];
      final selected = index == currentIndex;
      final color = selected ? AppColors.primary : AppColors.muted;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: InkResponse(
            onTap: () => onTap(index),
            radius: 36,
            child: SizedBox(
              height: 56,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 21,
                    color: color,
                    fill: selected ? 1 : 0,
                  ),
                  const SizedBox(height: 2),
                  // Shrinks a long label on a narrow phone instead of
                  // cutting its last letter.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Figtree',
                        fontSize: 10.5,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final half = items.length ~/ 2;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
        // The labels share one row, so very large text is capped here.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x5916224D),
                  blurRadius: 30,
                  spreadRadius: -10,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(32),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: SizedBox(
                  height: 64,
                  child: Row(
                    children: [
                      for (var i = 0; i < half; i++) tab(i),
                      SizedBox(
                        width: 70,
                        child: Center(
                          child: IconButton(
                            tooltip: 'Tulis jurnal',
                            onPressed: onWrite,
                            iconSize: 28,
                            style: IconButton.styleFrom(
                              fixedSize: const Size(52, 52),
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(AppIcons.plus),
                          ),
                        ),
                      ),
                      for (var i = half; i < items.length; i++) tab(i),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
