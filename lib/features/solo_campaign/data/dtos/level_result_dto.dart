import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../puzzle_engine/domain/entities/difficulty_tier.dart';
import '../../domain/entities/level_result.dart';

/// Firestore <-> [LevelResult] mapping. Field names mirror the schema
/// pinned by firestore.rules; the create/update keys list there is
/// authoritative.
class LevelResultDto {
  const LevelResultDto._();

  static LevelResult fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    if (d == null) {
      throw StateError(
        'LevelResultDto.fromDoc called on missing doc ${doc.id}',
      );
    }
    return LevelResult(
      levelId: _int(d['levelId']),
      tier: DifficultyTier.fromId(d['tier'] as String),
      firstClearedAt: _ts(d['firstClearedAt']),
      lastPlayedAt: _ts(d['lastPlayedAt']),
      attempts: _int(d['attempts']),
      bestTimeMs: _int(d['bestTimeMs']),
      bestLivesLeft: _int(d['bestLivesLeft']),
      stars: _int(d['stars']),
    );
  }

  /// First-ever write for a level. Stars/lives/time come from the run
  /// being recorded; attempts starts at 1.
  static Map<String, dynamic> createPayload({
    required int levelId,
    required DifficultyTier tier,
    required int timeMs,
    required int livesLeft,
    required int stars,
  }) {
    final now = FieldValue.serverTimestamp();
    return {
      'levelId': levelId,
      'tier': tier.id,
      'firstClearedAt': now,
      'lastPlayedAt': now,
      'attempts': 1,
      'bestTimeMs': timeMs,
      'bestLivesLeft': livesLeft,
      'stars': stars,
    };
  }

  /// Partial update preserving `firstClearedAt`/`tier`/`levelId` (rules
  /// enforce equality on those). Caller pre-computes the monotonically
  /// improved bestTime / bestLives / stars values.
  static Map<String, dynamic> updatePayload({
    required int attempts,
    required int bestTimeMs,
    required int bestLivesLeft,
    required int stars,
  }) {
    return {
      'lastPlayedAt': FieldValue.serverTimestamp(),
      'attempts': attempts,
      'bestTimeMs': bestTimeMs,
      'bestLivesLeft': bestLivesLeft,
      'stars': stars,
    };
  }

  static int _int(Object? v) => (v as num?)?.toInt() ?? 0;
  static DateTime _ts(Object? v) {
    if (v is Timestamp) return v.toDate();
    return DateTime.now();
  }
}
