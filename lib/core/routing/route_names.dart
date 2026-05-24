/// Centralized route path constants. Use these everywhere instead of
/// hand-typing strings — keeps refactors safe and prevents typos.
class Routes {
  Routes._();

  // Top-level
  static const splash = '/splash';
  static const signIn = '/sign-in';

  // Bottom-nav tabs (live inside the StatefulShellRoute)
  static const home = '/home';
  static const ranks = '/ranks';
  static const profile = '/profile';

  // Play modes — pushed above the shell so the bottom nav hides
  static const solo = '/solo';
  static const ranked = '/ranked';
  static const room = '/room';
  static const daily = '/daily';

  /// `/solo/tier/easy` etc.
  static String soloTier(String tierId) => '/solo/tier/$tierId';

  /// `/solo/play/42` — playable level by id.
  static String soloPlay(int levelId) => '/solo/play/$levelId';
}
