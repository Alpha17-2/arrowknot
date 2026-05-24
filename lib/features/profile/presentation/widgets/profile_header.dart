import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../auth/domain/entities/app_user.dart';

/// Gradient hero at the top of the profile screen.
///
/// Renders a peach→pink wash, a circular avatar with an edit pencil
/// overlay, the user's display name + email, and two stat pills
/// (level + ELO). No back arrow — profile is a bottom-nav tab so there's
/// nothing to pop back to.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.user,
    required this.level,
    required this.elo,
    required this.onEditAvatar,
    required this.onSettings,
    super.key,
  });

  final AppUser user;
  final int level;
  final int elo;
  final VoidCallback onEditAvatar;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.profileHeader),
      padding: EdgeInsets.fromLTRB(
        context.horizontalGutter,
        12 * scale,
        context.horizontalGutter,
        28 * scale,
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopActions(onSettings: onSettings),
            SizedBox(height: 18 * scale),
            _IdentityRow(
              user: user,
              level: level,
              elo: elo,
              onEditAvatar: onEditAvatar,
            ),
          ],
        ),
      ),
    );
  }
}

class _TopActions extends StatelessWidget {
  const _TopActions({required this.onSettings});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        _IconChip(
          icon: Icons.settings_rounded,
          background: AppColors.overlayLight,
          onTap: onSettings,
        ),
      ],
    );
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip({
    required this.icon,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    final size = (40 * scale).clamp(36.0, 48.0);
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: 22 * scale,
            color: AppColors.textInverse,
          ),
        ),
      ),
    );
  }
}

class _IdentityRow extends StatelessWidget {
  const _IdentityRow({
    required this.user,
    required this.level,
    required this.elo,
    required this.onEditAvatar,
  });

  final AppUser user;
  final int level;
  final int elo;
  final VoidCallback onEditAvatar;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _Avatar(user: user, onEdit: onEditAvatar),
        SizedBox(width: 16 * scale),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                user.nameOrFallback,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: context.sp(24),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textInverse,
                  height: 1.1,
                  letterSpacing: -0.4,
                ),
              ),
              SizedBox(height: 2 * scale),
              Text(
                user.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: context.sp(13),
                  color: AppColors.textInverse.withValues(alpha: 0.85),
                ),
              ),
              SizedBox(height: 10 * scale),
              Wrap(
                spacing: 8 * scale,
                runSpacing: 6 * scale,
                children: [
                  _StatChip(
                    icon: Icons.shield_rounded,
                    label: 'level $level',
                    background: AppColors.overlayLight,
                    foreground: AppColors.textInverse,
                  ),
                  _StatChip(
                    icon: Icons.emoji_events_rounded,
                    label: '$elo',
                    background: AppColors.yellow,
                    foreground: AppColors.textOnYellow,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.user, required this.onEdit});

  final AppUser user;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    final size = (96 * scale).clamp(80.0, 112.0);
    final color = AppColors.avatarFor(user.uid);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.textInverse.withValues(alpha: 0.5),
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              user.initials,
              style: TextStyle(
                fontSize: context.sp(32),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.0,
              ),
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: _EditPencil(onTap: onEdit),
          ),
        ],
      ),
    );
  }
}

class _EditPencil extends StatelessWidget {
  const _EditPencil({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = (30 * context.scale).clamp(26.0, 34.0);
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            Icons.edit_rounded,
            size: size * 0.5,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10 * scale,
        vertical: 5 * scale,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: context.sp(14), color: foreground),
          SizedBox(width: 4 * scale),
          Text(
            label,
            style: TextStyle(
              fontSize: context.sp(13),
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}
