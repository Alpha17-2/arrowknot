import 'package:flutter/material.dart';

/// Arrowknot design system colors.
///
/// Organized into:
/// 1. Brand colors — main palette with light/base/dark variants
/// 2. Semantic colors — surfaces, text, states
/// 3. Arrow tile colors — used on the puzzle board
/// 4. Avatar palette — deterministic colors for player avatars
/// 5. Gradients — pre-built [LinearGradient] combinations per screen
///
/// All colors are const so they can be used in const constructors.
class AppColors {
  AppColors._();

  // ─────────────────────────────────────────────────────────────────
  // 1. BRAND PALETTE
  // ─────────────────────────────────────────────────────────────────

  // Coral — primary action color (used on main CTA buttons, hearts)
  static const Color coralLight = Color(0xFFFFB3B3);
  static const Color coral = Color(0xFFFF6B6B);
  static const Color coralDark = Color(0xFFC94545);

  // Teal — secondary actions, success accents, "join room" buttons
  static const Color tealLight = Color(0xFF95E1D3);
  static const Color teal = Color(0xFF4ECDC4);
  static const Color tealDark = Color(0xFF2A9D95);

  // Yellow — coins, hints, highlighted CTAs on dark backgrounds
  static const Color yellowLight = Color(0xFFFFEDA0);
  static const Color yellow = Color(0xFFFFD93D);
  static const Color yellowDark = Color(0xFFCCA000);

  // Lavender — friend rooms, gems, social features
  static const Color lavenderLight = Color(0xFFE0CFFF);
  static const Color lavender = Color(0xFFC5A3FF);
  static const Color lavenderDark = Color(0xFF7A52CC);

  // Mint — gentler teal variant, used for "daily" mode tile
  static const Color mintLight = Color(0xFFC4F0E5);
  static const Color mint = Color(0xFF95E1D3);
  static const Color mintDark = Color(0xFF5BB8A6);

  // Peach — splash gradient top, energetic accent
  static const Color peachLight = Color(0xFFFFB58A);
  static const Color peach = Color(0xFFFF8E53);
  static const Color peachDark = Color(0xFFC44BAA);

  // Pink — splash gradient middle, celebration moments
  static const Color pinkLight = Color(0xFFFFA8C5);
  static const Color pink = Color(0xFFFF6B9D);
  static const Color pinkDark = Color(0xFFC44B7A);

  // Salmon — alternate red variant for arrow tiles
  static const Color salmon = Color(0xFFF38181);
  static const Color salmonDark = Color(0xFFC9595A);

  // ─────────────────────────────────────────────────────────────────
  // 2. SURFACES & TEXT
  // ─────────────────────────────────────────────────────────────────

  /// Main app background — warm cream, soft on the eyes
  static const Color background = Color(0xFFFFF4E6);

  /// Card / elevated surface — pure white
  static const Color surface = Color(0xFFFFFFFF);

  /// Secondary surface — slight cream tint for nested cards
  static const Color surfaceSecondary = Color(0xFFFFFAF0);

  /// Disabled / placeholder surface
  static const Color surfaceMuted = Color(0xFFF1EFE8);

  /// Primary text — dark brown, warmer than pure black
  static const Color textPrimary = Color(0xFF5C3E1F);

  /// Secondary text — muted brown for labels, captions
  static const Color textMuted = Color(0xFF8B6F47);

  /// Tertiary text — for hints, placeholders
  static const Color textHint = Color(0xFFB4B2A9);

  /// Inverted text — for use on dark / colored backgrounds
  static const Color textInverse = Color(0xFFFFFFFF);

  /// Text color used ON yellow backgrounds (yellow + white = unreadable)
  static const Color textOnYellow = Color(0xFF6B4A00);

  /// Text color used ON mint/teal-light backgrounds
  static const Color textOnMint = Color(0xFF1A5D57);

  /// Border / divider — subtle gray-tan
  static const Color border = Color(0xFFD3D1C7);

  /// Stronger border for emphasis (e.g. focused inputs)
  static const Color borderStrong = Color(0xFFB4B2A9);

  // ─────────────────────────────────────────────────────────────────
  // 3. STATE COLORS
  // ─────────────────────────────────────────────────────────────────

  static const Color success = Color(0xFF4ECDC4);
  static const Color successDark = Color(0xFF2A9D95);
  static const Color warning = Color(0xFFFFD93D);
  static const Color warningDark = Color(0xFFCCA000);
  static const Color error = Color(0xFFFF6B6B);
  static const Color errorDark = Color(0xFFC94545);
  static const Color info = Color(0xFFC5A3FF);
  static const Color infoDark = Color(0xFF7A52CC);

  // ─────────────────────────────────────────────────────────────────
  // 4. ARROW TILE COLORS
  // ─────────────────────────────────────────────────────────────────
  // Used on the puzzle board. Each arrow direction or skin can pick from
  // these. The `_shadow` variant is the chunky 3D bottom border.

  static const Color arrowCoral = coral;
  static const Color arrowCoralShadow = coralDark;

  static const Color arrowTeal = teal;
  static const Color arrowTealShadow = tealDark;

  static const Color arrowYellow = yellow;
  static const Color arrowYellowShadow = yellowDark;

  static const Color arrowLavender = lavender;
  static const Color arrowLavenderShadow = lavenderDark;

  static const Color arrowMint = mint;
  static const Color arrowMintShadow = mintDark;

  static const Color arrowPeach = peach;
  static const Color arrowPeachShadow = peachDark;

  static const Color arrowSalmon = salmon;
  static const Color arrowSalmonShadow = salmonDark;

  /// Obstacle (immovable block) — neutral gray-tan
  static const Color arrowObstacle = Color(0xFFF1EFE8);
  static const Color arrowObstacleShadow = Color(0xFFB4B2A9);

  /// All arrow colors as a list — useful for [PuzzleGenerator] to pick
  /// random colors per tile, or for rendering legends.
  static const List<Color> arrowPalette = [
    arrowCoral,
    arrowTeal,
    arrowYellow,
    arrowLavender,
    arrowMint,
    arrowPeach,
    arrowSalmon,
  ];

  /// Matched 1:1 with [arrowPalette] for the chunky bottom border.
  static const List<Color> arrowShadowPalette = [
    arrowCoralShadow,
    arrowTealShadow,
    arrowYellowShadow,
    arrowLavenderShadow,
    arrowMintShadow,
    arrowPeachShadow,
    arrowSalmonShadow,
  ];

  // ─────────────────────────────────────────────────────────────────
  // 5. AVATAR COLORS
  // ─────────────────────────────────────────────────────────────────
  // For player avatars — pick deterministically by hashing the uid so the
  // same player always gets the same color across sessions and devices.

  static const List<Color> avatarPalette = [
    coral,
    teal,
    yellow,
    lavender,
    mint,
    peach,
    pink,
    salmon,
  ];

  static const List<Color> avatarShadowPalette = [
    coralDark,
    tealDark,
    yellowDark,
    lavenderDark,
    mintDark,
    peachDark,
    pinkDark,
    salmonDark,
  ];

  /// Deterministically pick an avatar color for a given uid.
  ///
  /// Same uid → same color every time, on every device.
  static Color avatarFor(String uid) {
    final index = uid.hashCode.abs() % avatarPalette.length;
    return avatarPalette[index];
  }

  static Color avatarShadowFor(String uid) {
    final index = uid.hashCode.abs() % avatarShadowPalette.length;
    return avatarShadowPalette[index];
  }

  // ─────────────────────────────────────────────────────────────────
  // 6. PODIUM COLORS (room results, leaderboard top 3)
  // ─────────────────────────────────────────────────────────────────

  static const Color podiumGold = yellow;
  static const Color podiumGoldDark = yellowDark;
  static const Color podiumSilver = Color(0xFFB4B2A9);
  static const Color podiumSilverDark = Color(0xFF8B8980);
  static const Color podiumBronze = peach;
  static const Color podiumBronzeDark = peachDark;

  // ─────────────────────────────────────────────────────────────────
  // 7. OVERLAYS
  // ─────────────────────────────────────────────────────────────────

  /// Modal/dialog scrim
  static const Color scrim = Color(0x99000000); // 60% black

  /// Light overlay on colored surfaces (e.g. pill on a gradient bg)
  static const Color overlayLight = Color(0x33FFFFFF); // 20% white
  static const Color overlayMedium = Color(0x40FFFFFF); // 25% white
  static const Color overlayStrong = Color(0x80FFFFFF); // 50% white

  /// Dark overlay (for chunky button shadows)
  static const Color buttonShadowDark = Color(0x29000000); // 16% black
}

// ═════════════════════════════════════════════════════════════════════
// GRADIENT COMBINATIONS
// ═════════════════════════════════════════════════════════════════════

/// Pre-built [LinearGradient] combinations used across the app.
///
/// Each gradient is a const factory — use directly in
/// `BoxDecoration(gradient: AppGradients.splash)`.
class AppGradients {
  AppGradients._();

  // ─────────────────────────────────────────────────────────────────
  // FULL-SCREEN BACKGROUNDS
  // ─────────────────────────────────────────────────────────────────

  /// Splash + auth screen background — warm sunset feel.
  /// Direction: top → bottom, peach → pink → magenta.
  static const LinearGradient splash = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFF8E53), // peach
      Color(0xFFFF6B9D), // pink
      Color(0xFFC44BAA), // magenta
    ],
    stops: [0.0, 0.55, 1.0],
  );

  /// Ranked 1v1 matchmaking — calm, focused, competitive.
  /// Direction: top → bottom, teal → blue.
  static const LinearGradient ranked = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF4ECDC4), // teal
      Color(0xFF44A3D9), // blue
    ],
  );

  /// Friend room entry — social, playful, "friends gathering".
  /// Direction: top → bottom, lavender → pink.
  static const LinearGradient friendRoom = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFC5A3FF), // lavender
      Color(0xFFFF6B9D), // pink
    ],
  );

  /// Victory / results screen — celebratory, golden hour.
  /// Direction: top → bottom, yellow → peach.
  static const LinearGradient victory = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFFD93D), // yellow
      Color(0xFFFF8E53), // peach
    ],
  );

  /// Defeat / game over — somber but not depressing.
  /// Direction: top → bottom, muted coral → muted purple.
  static const LinearGradient defeat = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFE89090), // muted coral
      Color(0xFF8B6F8F), // muted purple
    ],
  );

  // ─────────────────────────────────────────────────────────────────
  // CARD / HERO GRADIENTS (135° diagonal)
  // ─────────────────────────────────────────────────────────────────

  /// "Continue level X" hero card on home screen.
  /// Direction: top-left → bottom-right, peach → pink.
  static const LinearGradient continueCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFF8E53), // peach
      Color(0xFFFF6B9D), // pink
    ],
  );

  /// Friend room code card — purple → pink, social vibe.
  static const LinearGradient roomCodeCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFC5A3FF), // lavender
      Color(0xFFFF6B9D), // pink
    ],
  );

  /// Profile header card — same as continue, used as banner.
  static const LinearGradient profileHeader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFF8E53),
      Color(0xFFFF6B9D),
    ],
  );

  /// Featured shop item / premium pack accent.
  static const LinearGradient featured = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFC5A3FF), // lavender
      Color(0xFFFF6B9D), // pink
    ],
  );

  /// XP progress bar fill.
  static const LinearGradient xpBar = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFFF8E53),
      Color(0xFFFF6B9D),
    ],
  );

  // ─────────────────────────────────────────────────────────────────
  // ARROW SKIN GRADIENTS (for unlockable cosmetics)
  // ─────────────────────────────────────────────────────────────────

  /// "Ocean" skin — cool blues.
  static const LinearGradient skinOcean = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF4ECDC4),
      Color(0xFF44A3D9),
    ],
  );

  /// "Lava" skin — hot reds and oranges.
  static const LinearGradient skinLava = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFD93D),
      Color(0xFFFF6B6B),
    ],
  );

  /// "Cosmic" skin — deep purples.
  static const LinearGradient skinCosmic = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFC5A3FF),
      Color(0xFF7A52CC),
    ],
  );

  /// "Galaxy" skin — pink to purple, premium look.
  static const LinearGradient skinGalaxy = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFF6B9D),
      Color(0xFF7A52CC),
    ],
  );

  /// "Sunset" skin — warm gradient.
  static const LinearGradient skinSunset = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFD93D),
      Color(0xFFFF8E53),
      Color(0xFFFF6B9D),
    ],
  );

  /// "Neon" skin — vibrant cyan to magenta.
  static const LinearGradient skinNeon = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF4ECDC4),
      Color(0xFFC5A3FF),
      Color(0xFFFF6B9D),
    ],
  );

  /// "Gold" skin — earned by winning 50 ranked matches.
  static const LinearGradient skinGold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFEDA0),
      Color(0xFFFFD93D),
      Color(0xFFCCA000),
    ],
  );

  // ─────────────────────────────────────────────────────────────────
  // SUBTLE / UI GRADIENTS
  // ─────────────────────────────────────────────────────────────────

  /// Subtle background wash — used on secondary screens where the full
  /// splash gradient would be too loud.
  static const LinearGradient subtleWarm = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFFF4E6), // cream
      Color(0xFFFFE5C5), // warm cream
    ],
  );

  /// Modal/sheet backdrop — fades from transparent at top.
  static const LinearGradient sheetBackdrop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x00000000),
      Color(0x80000000),
    ],
  );

  /// Progress bar background on dark cards.
  static const LinearGradient progressTrack = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0x33FFFFFF),
      Color(0x66FFFFFF),
    ],
  );
}
