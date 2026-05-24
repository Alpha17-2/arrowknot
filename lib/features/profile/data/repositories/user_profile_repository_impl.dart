import 'package:firebase_core/firebase_core.dart';

import '../../../../core/errors/failure.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/user_profile_repository.dart';
import '../datasources/user_profile_remote_datasource.dart';
import '../dtos/user_profile_dto.dart';

class UserProfileRepositoryImpl implements UserProfileRepository {
  UserProfileRepositoryImpl({required UserProfileRemoteDataSource remote})
      : _remote = remote;

  final UserProfileRemoteDataSource _remote;

  @override
  Stream<UserProfile> watch(String uid) {
    return _remote
        .watchDoc(uid)
        .where((snap) => snap.exists && snap.data() != null)
        .map(UserProfileDto.fromDoc)
        .handleError((Object err) {
      throw _map(err);
    });
  }

  @override
  Future<UserProfile?> fetch(String uid) async {
    try {
      final snap = await _remote.fetchDoc(uid);
      if (!snap.exists || snap.data() == null) return null;
      return UserProfileDto.fromDoc(snap);
    } catch (e) {
      throw _map(e);
    }
  }

  @override
  Future<UserProfile> createForNewUser(AppUser identity) async {
    final data = UserProfileDto.newUserDoc(
      uid: identity.uid,
      displayName: identity.nameOrFallback,
      photoUrl: identity.photoUrl,
    );
    try {
      await _remote.createDoc(identity.uid, data);
    } catch (e) {
      throw _map(e);
    }
    // Re-read so callers get serverTimestamp-resolved values, not nulls.
    final fresh = await fetch(identity.uid);
    if (fresh == null) {
      throw const UnknownFailure(
        'Profile created but follow-up read returned no document',
      );
    }
    return fresh;
  }

  @override
  Future<void> touchLastSeen(String uid) async {
    try {
      await _remote.touchLastSeen(uid);
    } catch (_) {
      // Best-effort presence write — silent on failure.
    }
  }

  Failure _map(Object error) {
    if (error is FirebaseException) {
      return switch (error.code) {
        'unavailable' || 'deadline-exceeded' =>
          const NetworkFailure('Lost connection to Firestore'),
        'permission-denied' => UnknownFailure(
            'Profile access denied — check rules',
            code: error.code,
          ),
        _ => UnknownFailure(
            error.message ?? 'Firestore error',
            code: error.code,
          ),
      };
    }
    return UnknownFailure(error.toString());
  }
}
