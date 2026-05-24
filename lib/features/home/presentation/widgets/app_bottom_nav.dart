import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// Persistent bottom nav for the 4 main tabs.
///
/// White rounded-top card. Active tab is colored coral; inactive tabs are
/// muted. Tap forwards to [onTap] with the tapped index.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    required this.currentIndex,
    required this.onTap,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = <_NavItemData>[
    _NavItemData(
      label: 'home',
      iconActive: Icons.home_rounded,
      iconInactive: Icons.home_outlined,
    ),
    _NavItemData(
      label: 'ranks',
      iconActive: Icons.emoji_events_rounded,
      iconInactive: Icons.emoji_events_outlined,
    ),
    _NavItemData(
      label: 'profile',
      iconActive: Icons.person_rounded,
      iconInactive: Icons.person_outline_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            offset: Offset(0, -2),
            blurRadius: 12,
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        12 * context.scale,
        14 * context.scale,
        12 * context.scale,
        14 * context.scale + bottomInset,
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final active = i == currentIndex;
          return Expanded(
            child: _NavItem(
              data: _items[i],
              active: active,
              onTap: () => onTap(i),
            ),
          );
        }),
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.label,
    required this.iconActive,
    required this.iconInactive,
  });

  final String label;
  final IconData iconActive;
  final IconData iconInactive;
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.data,
    required this.active,
    required this.onTap,
  });

  final _NavItemData data;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.coral : AppColors.textHint;
    return Semantics(
      button: true,
      selected: active,
      label: data.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 6 * context.scale),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                active ? data.iconActive : data.iconInactive,
                size: context.sp(26),
                color: color,
              ),
              SizedBox(height: 4 * context.scale),
              Text(
                data.label,
                style: TextStyle(
                  fontSize: context.sp(13),
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
