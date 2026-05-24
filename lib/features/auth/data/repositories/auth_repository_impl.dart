import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_dto.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required AuthRemoteDataSource remote}) : _remote = remote;

  final AuthRemoteDataSource _remote;
  final AppLogger _log = const AppLogger('AuthRepository');

  @override
  Stream<AppUser?> watchAuthState() =>
      _remote.authStateChanges().map(UserDto.fromFirebase);

  @override
  AppUser? get currentUser => UserDto.fromFirebase(_remote.currentUser);

  @override
  Future<AppUser> signInWithGoogle() async {
    _log.i('signInWithGoogle: start');
    try {
      final credential = await _remote.signInWithGoogle();
      final user = UserDto.fromFirebase(credential.user);
      if (user == null) {
        throw const AuthFailure(
          'Sign-in succeeded but no user was returned',
          code: 'null_user',
        );
      }
      _log.i('signInWithGoogle: success uid=${user.uid}');
      return user;
    } on Failure {
      rethrow;
    } on FirebaseAuthException catch (e, st) {
      _log.w('FirebaseAuthException ${e.code}: ${e.message}', e, st);
      throw AuthFailure(_friendlyFirebaseMessage(e), code: e.code);
    } on PlatformException catch (e, st) {
      _log.w('PlatformException ${e.code}: ${e.message}', e, st);
      throw _mapPlatformException(e);
    } catch (e, st) {
      _log.e('signInWithGoogle: unknown error', e, st);
      throw UnknownFailure(e.toString());
    }
  }

  @override
  Future<void> signOut() async {
    _log.i('signOut: start');
    await _remote.signOut();
    _log.i('signOut: done');
  }

  // ── Error mapping ──────────────────────────────────────────────

  String _friendlyFirebaseMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'account-exists-with-different-credential':
        return 'This email is already linked to a different sign-in method.';
      case 'invalid-credential':
        return 'Your Google credentials were rejected. Please try again.';
      case 'operation-not-allowed':
        return 'Google sign-in is disabled. Contact support.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'network-request-failed':
        return 'Check your internet connection and try again.';
      default:
        return e.message ?? 'Sign-in failed. Please try again.';
    }
  }

  Failure _mapPlatformException(PlatformException e) {
    switch (e.code) {
      case 'network_error':
        return const NetworkFailure();
      case 'sign_in_canceled':
      case 'sign_in_cancelled':
        return const CancelledByUserFailure();
      case 'sign_in_failed':
        // Most common cause on Android: missing SHA-1 in Firebase console.
        return AuthFailure(
          'Google sign-in failed (${e.code}). On Android, make sure your '
          'debug SHA-1 fingerprint is registered in the Firebase console.',
          code: e.code,
        );
      default:
        return AuthFailure(
          e.message ?? 'Sign-in failed (${e.code}).',
          code: e.code,
        );
    }
  }
}
