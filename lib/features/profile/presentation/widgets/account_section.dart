import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// Settings list shown under the "ACCOUNT" header.
///
/// First row is a sound-effects toggle; the rest are tappable rows.
/// State for the toggle is local-only for now — wire to shared_prefs
/// when the settings repository lands.
class AccountSection extends StatefulWidget {
  const AccountSection({
    required this.onNotifications,
    required this.onPrivacy,
    required this.onHelp,
    required this.onSignOut,
    super.key,
  });

  final VoidCallback onNotifications;
  final VoidCallback onPrivacy;
  final VoidCallback onHelp;
  final VoidCallback onSignOut;

  @override
  State<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<AccountSection> {
  bool _soundOn = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            offset: Offset(0, 3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          _ToggleRow(
            icon: Icons.volume_up_rounded,
            iconColor: AppColors.teal,
            label: 'sound effects',
            value: _soundOn,
            onChanged: (v) => setState(() => _soundOn = v),
          ),
          const _Divider(),
          _LinkRow(
            icon: Icons.notifications_rounded,
            iconColor: AppColors.yellow,
            label: 'notifications',
            onTap: widget.onNotifications,
          ),
          const _Divider(),
          _LinkRow(
            icon: Icons.shield_rounded,
            iconColor: AppColors.lavender,
            label: 'privacy',
            onTap: widget.onPrivacy,
          ),
          const _Divider(),
          _LinkRow(
            icon: Icons.help_outline_rounded,
            iconColor: AppColors.peach,
            label: 'help & support',
            onTap: widget.onHelp,
          ),
          const _Divider(),
          _LinkRow(
            icon: Icons.logout_rounded,
            iconColor: AppColors.textPrimary,
            label: 'sign out',
            onTap: widget.onSignOut,
          ),
        ],
      ),
    );
  }
}

// ─── Row primitives ────────────────────────────────────────────────────

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 16 * context.scale,
        vertical: 6 * context.scale,
      ),
      child: Row(
        children: [
          _LeadingIcon(icon: icon, color: iconColor),
          SizedBox(width: 14 * context.scale),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.sp(16),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.textInverse,
            activeTrackColor: AppColors.teal,
            inactiveThumbColor: AppColors.textInverse,
            inactiveTrackColor: AppColors.border,
            trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16 * context.scale,
          vertical: 14 * context.scale,
        ),
        child: Row(
          children: [
            _LeadingIcon(icon: icon, color: iconColor),
            SizedBox(width: 14 * context.scale),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: context.sp(16),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: context.sp(22),
              color: AppColors.textHint,
            ),
          ],
        ),
      ),
    );
  }
}

class _LeadingIcon extends StatelessWidget {
  const _LeadingIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final size = (28 * context.scale).clamp(24.0, 32.0);
    return SizedBox(
      width: size,
      height: size,
      child: Icon(icon, size: size, color: color),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16 * context.scale),
      child: const Divider(height: 1, thickness: 1, color: AppColors.border),
    );
  }
}
