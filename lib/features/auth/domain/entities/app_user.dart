/// Pure-domain user entity.
///
/// Has no knowledge of Firebase. Construct it via [UserDto.fromFirebase].
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;

  /// Best-effort name to show in UI when [displayName] is absent.
  String get nameOrFallback {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!;
    }
    final atIndex = email.indexOf('@');
    return atIndex > 0 ? email.substring(0, atIndex) : 'Player';
  }

  /// First letter(s) for avatar fallback.
  String get initials {
    final source = nameOrFallback.trim();
    if (source.isEmpty) return '?';
    final parts = source.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppUser &&
          other.uid == uid &&
          other.email == email &&
          other.displayName == displayName &&
          other.photoUrl == photoUrl;

  @override
  int get hashCode => Object.hash(uid, email, displayName, photoUrl);

  @override
  String toString() => 'AppUser(uid: $uid, email: $email)';
}
