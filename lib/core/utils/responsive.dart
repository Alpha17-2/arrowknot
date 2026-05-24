import 'package:flutter/material.dart';

/// Lightweight responsive helpers backed by [MediaQuery].
///
/// Design baseline is 390pt wide (iPhone 14 / typical modern Android). Use
/// [ResponsiveContext.sp] to scale font sizes against that baseline, and
/// [ResponsiveContext.horizontalGutter] for content padding that pulls in
/// on tablets so a single column doesn't stretch edge-to-edge.
///
/// We deliberately do NOT override [MediaQueryData.textScaler] anywhere —
/// the OS-level accessibility font size scaling stays in effect on top of
/// our baseline scale.
///
/// Usage:
///   Text('hi', style: TextStyle(fontSize: context.sp(18)));
///   Padding(padding: EdgeInsets.symmetric(horizontal: context.horizontalGutter));
extension ResponsiveContext on BuildContext {
  Size get screenSize => MediaQuery.sizeOf(this);
  double get screenWidth => screenSize.width;
  double get screenHeight => screenSize.height;

  /// Scale factor against a 390pt baseline, clamped to keep extremes sane.
  /// - Very narrow phones (320pt) → 0.85
  /// - Tablets (1024pt+) → 1.15
  double get scale {
    final raw = screenWidth / _baselineWidth;
    return raw.clamp(_minScale, _maxScale);
  }

  /// Scaled "logical pixel" — multiply a baseline size by [scale]. Use
  /// for fonts and small adornments. Short name so call sites stay tidy.
  double sp(double baseline) => baseline * scale;

  /// Horizontal page padding that centers content within a max column
  /// on wide screens. Phones get a flat 28pt; tablets share leftover
  /// space evenly so the content column never exceeds [_contentMaxWidth].
  double get horizontalGutter {
    if (screenWidth >= _tabletBreakpoint) {
      return ((screenWidth - _contentMaxWidth) / 2).clamp(28, double.infinity);
    }
    return 28;
  }

  bool get isCompact => screenWidth < _compactBreakpoint;
  bool get isTablet => screenWidth >= _tabletBreakpoint;
}

const double _baselineWidth = 390;
const double _minScale = 0.85;
const double _maxScale = 1.15;
const double _compactBreakpoint = 360;
const double _tabletBreakpoint = 600;
const double _contentMaxWidth = 480;
