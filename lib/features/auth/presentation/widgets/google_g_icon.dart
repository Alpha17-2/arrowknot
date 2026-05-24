import 'package:flutter/material.dart';

/// Placeholder for the multicolor Google "G" mark.
///
/// Google's brand guidelines require using their official asset rather than
/// re-drawing it. For now this renders a single-color stylized G so we have
/// something visible. Replace with the official asset (PNG/SVG) before
/// shipping to the Play Store.
///
/// Asset source: https://developers.google.com/identity/branding-guidelines
class GoogleGIcon extends StatelessWidget {
  const GoogleGIcon({this.size = 24, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          'G',
          style: TextStyle(
            fontSize: size * 0.95,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF4285F4), // Google blue
            height: 1.0,
          ),
        ),
      ),
    );
  }
}
