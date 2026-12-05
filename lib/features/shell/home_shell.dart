import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/soft_navigation_bar.dart';

import 'package:sela/app/theme/app_icons.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Pages scroll behind the floating bar and pad themselves clear of it.
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: SoftNavigationBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        onWrite: () => context.push('/journal/new'),
        items: const [
          SoftNavItem(
            icon: AppIcons.journal,
            selectedIcon: AppIcons.journalSelected,
            label: 'Jurnal',
          ),
          SoftNavItem(
            icon: AppIcons.insights,
            selectedIcon: AppIcons.insightsSelected,
            label: 'Pola',
          ),
          SoftNavItem(
            icon: AppIcons.chat,
            selectedIcon: AppIcons.chatSelected,
            label: 'Companion',
          ),
          SoftNavItem(
            icon: AppIcons.person,
            selectedIcon: AppIcons.personSelected,
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
