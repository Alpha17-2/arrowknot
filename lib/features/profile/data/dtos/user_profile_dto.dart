import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/user_profile.dart';

/// Firestore <-> [UserProfile] mapping. Lives in `data/` so the domain
/// layer stays free of Firebase types.
///
/// Starting values in [newUserDoc] must match the constraints in
/// firestore.rules — the `users/{uid}` create rule rejects writes with
/// wrong starting ELO, coins, etc.
class UserProfileDto {
  const UserProfileDto._();

  static UserProfile fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    if (d == null) {
      throw StateError('UserProfileDto.fromDoc called on missing doc ${doc.id}');
    }
    return UserProfile(
      uid: d['uid'] as String,
      displayName: d['displayName'] as String? ?? 'Player',
      photoUrl: d['photoUrl'] as String?,
      createdAt: _ts(d['createdAt']),
      lastSeenAt: _ts(d['lastSeenAt']),
      coins: _int(d['coins']),
      xp: _int(d['xp']),
      level: _int(d['level']),
      elo: _int(d['elo']),
      rankedWins: _int(d['rankedWins']),
      rankedLosses: _int(d['rankedLosses']),
      rankedDraws: _int(d['rankedDraws']),
      rankedGamesPlayed: _int(d['rankedGamesPlayed']),
      currentStreak: _int(d['currentStreak']),
      longestStreak: _int(d['longestStreak']),
      lastStreakDay: d['lastStreakDay'] as String?,
      bannedUntil: (d['bannedUntil'] as Timestamp?)?.toDate(),
    );
  }

  /// Map for the very first write of `users/{uid}`. Defaults are pinned
  /// to satisfy the security rules' create-clause.
  static Map<String, dynamic> newUserDoc({
    required String uid,
    required String displayName,
    required String? photoUrl,
  }) {
    final now = FieldValue.serverTimestamp();
    return {
      'uid': uid,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'createdAt': now,
      'lastSeenAt': now,
      'coins': 0,
      'xp': 0,
      'level': 1,
      'elo': 1200,
      'rankedWins': 0,
      'rankedLosses': 0,
      'rankedDraws': 0,
      'rankedGamesPlayed': 0,
      'currentStreak': 0,
      'longestStreak': 0,
      'lastStreakDay': null,
      'bannedUntil': null,
    };
  }

  // Defensive coercion: Firestore can hand back int OR num depending on
  // whether a Cloud Function wrote it as a long.
  static int _int(Object? v) => (v as num?)?.toInt() ?? 0;

  // serverTimestamp() reads back as null between write and server-side
  // resolution. Treat null as "now" so the UI doesn't crash on the
  // optimistic local snapshot.
  static DateTime _ts(Object? v) {
    if (v is Timestamp) return v.toDate();
    return DateTime.now();
  }
}
