import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../viewmodels/auth_controller.dart';
import '../viewmodels/auth_state.dart';
import '../widgets/feature_pills.dart';
import '../../../../core/widgets/floating_arrow_tile.dart';
import '../widgets/google_sign_in_button.dart';

/// Sign-in entry point. Single CTA: Continue with Google.
///
/// Layout:
///   - Full-bleed splash gradient
///   - 4 decorative floating arrow tiles in the upper half
///   - Title + tagline centered
///   - Google sign-in button (with loading state)
///   - Terms / privacy line
///   - Feature pills strip near the bottom
///
/// Responsive strategy: see [core/utils/responsive.dart]. Decorations use
/// percentage-of-area positioning via [LayoutBuilder] so they don't
/// crowd the content on small phones or float in a void on tall ones.
class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Surface failures as snackbars when the controller flips to an
    // unauthenticated state carrying an error.
    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      if (next is AuthUnauthenticated && next.lastError != null) {
        _showError(context, next.lastError!);
      }
    });

    final state = ref.watch(authControllerProvider);
    final isLoading = state is AuthSigningIn;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.splash),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  _FloatingDecorations(area: constraints.biggest),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.horizontalGutter,
                    ),
                    child: _Content(
                      isLoading: isLoading,
                      onGoogleTap: () => ref
                          .read(authControllerProvider.notifier)
                          .signInWithGoogle(),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _showError(BuildContext context, Failure failure) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.coralDark,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Text(
          failure.message,
          style: const TextStyle(
            color: AppColors.textInverse,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ─── Layout pieces ──────────────────────────────────────────────────────

class _FloatingDecorations extends StatelessWidget {
  const _FloatingDecorations({required this.area});

  final Size area;

  @override
  Widget build(BuildContext context) {
    final w = area.width;
    final h = area.height;
    // Tile size scales with width, clamped so it never feels tiny or huge.
    final tile = (context.scale * 56).clamp(46.0, 72.0);

    return Stack(
      children: [
        Positioned(
          top: h * 0.04,
          left: w * 0.07,
          child: FloatingArrowTile(
            color: AppColors.yellow,
            shadowColor: AppColors.yellowDark,
            icon: Icons.arrow_upward_rounded,
            size: tile,
            rotationDegrees: -12,
          ),
        ),
        Positioned(
          top: h * 0.11,
          right: w * 0.09,
          child: FloatingArrowTile(
            color: AppColors.teal,
            shadowColor: AppColors.tealDark,
            icon: Icons.arrow_forward_rounded,
            size: tile,
            rotationDegrees: 10,
          ),
        ),
        Positioned(
          top: h * 0.24,
          left: w * 0.13,
          child: FloatingArrowTile(
            color: AppColors.mint,
            shadowColor: AppColors.mintDark,
            icon: Icons.arrow_back_rounded,
            size: tile,
            rotationDegrees: -6,
          ),
        ),
        Positioned(
          top: h * 0.32,
          right: w * 0.15,
          child: FloatingArrowTile(
            color: AppColors.coralLight,
            shadowColor: AppColors.coral,
            icon: Icons.arrow_downward_rounded,
            size: tile,
            rotationDegrees: 8,
            opacity: 0.85,
          ),
        ),
      ],
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.isLoading, required this.onGoogleTap});

  final bool isLoading;
  final VoidCallback onGoogleTap;

  @override
  Widget build(BuildContext context) {
    final scale = context.scale;
    return Padding(
      padding: EdgeInsets.only(bottom: 28 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(flex: 5),
          Text(
            'Arrowknot',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.sp(52),
              fontWeight: FontWeight.w800,
              color: AppColors.textInverse,
              letterSpacing: -1.2,
              height: 1.0,
            ),
          ),
          SizedBox(height: 12 * scale),
          Text(
            'Tap. Untangle. Escape.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: context.sp(18),
              fontWeight: FontWeight.w500,
              color: AppColors.textInverse,
              letterSpacing: -0.2,
            ),
          ),
          SizedBox(height: 36 * scale),
          GoogleSignInButton(
            onPressed: onGoogleTap,
            isLoading: isLoading,
          ),
          SizedBox(height: 18 * scale),
          _TermsLine(faded: isLoading),
          if (isLoading) ...[
            SizedBox(height: 14 * scale),
            Text(
              'Setting up your profile…',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.sp(14),
                fontWeight: FontWeight.w500,
                color: AppColors.textInverse,
              ),
            ),
          ],
          const Spacer(flex: 4),
          const FeaturePills(),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _TermsLine extends StatelessWidget {
  const _TermsLine({required this.faded});

  final bool faded;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontSize: context.sp(13),
      color: AppColors.textInverse.withValues(alpha: faded ? 0.7 : 0.9),
    );
    final link = base.copyWith(
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.textInverse.withValues(alpha: 0.6),
    );
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'By continuing you agree to our\n'),
          TextSpan(text: 'Terms', style: link),
          const TextSpan(text: ' & '),
          TextSpan(text: 'Privacy policy', style: link),
        ],
      ),
    );
  }
}
