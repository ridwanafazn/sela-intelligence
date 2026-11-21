import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/soft_navigation_bar.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: SoftNavigationBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        items: const [
          SoftNavItem(
            icon: Icons.menu_book_outlined,
            selectedIcon: Icons.menu_book,
            label: 'Jurnal',
          ),
          SoftNavItem(
            icon: Icons.insights_outlined,
            selectedIcon: Icons.insights,
            label: 'Insight',
          ),
          SoftNavItem(
            icon: Icons.forum_outlined,
            selectedIcon: Icons.forum,
            label: 'Companion',
          ),
          SoftNavItem(
            icon: Icons.person_outline,
            selectedIcon: Icons.person,
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
