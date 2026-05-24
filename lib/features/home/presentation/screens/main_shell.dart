import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../widgets/app_bottom_nav.dart';

/// Hosts the [StatefulNavigationShell] used by the 4 main tabs and renders
/// the persistent bottom nav under them.
///
/// Tap a nav item → `shell.goBranch(i)` swaps the visible branch while
/// preserving each branch's nav stack and widget state.
class MainShell extends StatelessWidget {
  const MainShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: shell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: shell.currentIndex,
        onTap: (i) => shell.goBranch(
          i,
          // Tapping the active tab pops to its root.
          initialLocation: i == shell.currentIndex,
        ),
      ),
    );
  }
}
