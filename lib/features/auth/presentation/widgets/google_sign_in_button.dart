import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';

/// Chunky white "Continue with Google" button.
///
/// Has two visual states:
///   - idle: G logo + "continue with google"
///   - loading: circular spinner + "signing in..."
///
/// While [isLoading] is true the button rejects taps. Sizing scales via
/// [ResponsiveContext] so the button feels right on both 320pt phones and
/// 480pt tablets.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    required this.onPressed,
    this.isLoading = false,
    super.key,
  });

  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    final height = (60 * scale).clamp(54.0, 72.0);
    final radius = (18 * scale).clamp(14.0, 22.0);
    final iconSize = (22 * scale).clamp(18.0, 28.0);

    return Semantics(
      button: true,
      enabled: !isLoading,
      label: isLoading ? 'Signing in' : 'Continue with Google',
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: 24 * scale),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: const Border(
                bottom: BorderSide(color: AppColors.border, width: 3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    width: iconSize,
                    height: iconSize,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(AppColors.coral),
                    ),
                  )
                else
                  FaIcon(
                    FontAwesomeIcons.google,
                    color: AppColors.textPrimary,
                    size: iconSize,
                  ),
                SizedBox(width: 14 * scale),
                Text(
                  isLoading ? 'signing in…' : 'Continue with google',
                  style: TextStyle(
                    fontSize: context.sp(18),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
