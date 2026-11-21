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
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.outlineSoft),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            for (var index = 0; index < items.length; index++)
              Expanded(
                child: Semantics(
                  selected: currentIndex == index,
                  button: true,
                  label: items[index].label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => onTap(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      height: 56,
                      decoration: BoxDecoration(
                        color: currentIndex == index
                            ? AppColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(23),
                        boxShadow: currentIndex == index
                            ? AppColors.primaryGlow
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            currentIndex == index
                                ? items[index].selectedIcon
                                : items[index].icon,
                            size: 20,
                            color: currentIndex == index
                                ? Colors.white
                                : AppColors.muted,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[index].label,
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 10,
                              fontWeight: currentIndex == index
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: currentIndex == index
                                  ? Colors.white
                                  : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
