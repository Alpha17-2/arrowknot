import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../auth/domain/entities/app_user.dart';

/// Top bar on the home screen: circular avatar, "hello, {name}", coins
/// pill, ELO pill.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    required this.user,
    required this.coins,
    required this.elo,
    super.key,
  });

  final AppUser user;
  final int coins;
  final int elo;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Avatar(user: user),
        SizedBox(width: 12 * context.scale),
        Expanded(child: _Greeting(name: user.nameOrFallback)),
        SizedBox(width: 8 * context.scale),
        _StatPill(
          background: AppColors.yellow,
          shadow: AppColors.yellowDark,
          icon: Icons.attach_money_rounded,
          iconBg: AppColors.yellowDark,
          value: _formatNumber(coins),
          valueColor: AppColors.textOnYellow,
        ),
        SizedBox(width: 8 * context.scale),
        _StatPill(
          background: AppColors.lavender,
          shadow: AppColors.lavenderDark,
          icon: Icons.emoji_events_rounded,
          iconBg: AppColors.lavenderDark,
          value: '$elo',
          valueColor: AppColors.textInverse,
        ),
      ],
    );
  }

  static String _formatNumber(int n) {
    final s = n.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final size = (52 * context.scale).clamp(44.0, 60.0);
    final color = AppColors.avatarFor(user.uid);
    final shadow = AppColors.avatarShadowFor(user.uid);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: shadow, offset: const Offset(0, 3), blurRadius: 0),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        user.initials,
        style: TextStyle(
          fontSize: context.sp(18),
          fontWeight: FontWeight.w800,
          color: AppColors.textInverse,
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'hello,',
          style: TextStyle(
            fontSize: context.sp(14),
            color: AppColors.textMuted,
            height: 1.1,
          ),
        ),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: context.sp(18),
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.background,
    required this.shadow,
    required this.icon,
    required this.iconBg,
    required this.value,
    required this.valueColor,
  });

  final Color background;
  final Color shadow;
  final IconData icon;
  final Color iconBg;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      padding: EdgeInsets.fromLTRB(6 * scale, 5 * scale, 12 * scale, 5 * scale),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(color: shadow, offset: const Offset(0, 3), blurRadius: 0),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22 * scale,
            height: 22 * scale,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(icon, size: 14 * scale, color: AppColors.textInverse),
          ),
          SizedBox(width: 6 * scale),
          Text(
            value,
            style: TextStyle(
              fontSize: context.sp(15),
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
