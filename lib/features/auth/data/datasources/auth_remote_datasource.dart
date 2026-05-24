import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/utils/logger.dart';

/// Thin wrapper around FirebaseAuth + GoogleSignIn.
///
/// Knows nothing about domain types — returns Firebase types directly. The
/// repository layer translates these into [AppUser] and catches platform
/// exceptions.
class AuthRemoteDataSource {
  AuthRemoteDataSource({
    required FirebaseAuth firebaseAuth,
    required GoogleSignIn googleSignIn,
  })  : _auth = firebaseAuth,
        _googleSignIn = googleSignIn;

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  final AppLogger _log = const AppLogger('AuthRemoteDataSource');

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Drives the Google chooser, exchanges the OAuth token with Firebase,
  /// returns the resulting [UserCredential].
  ///
  /// Throws [CancelledByUserFailure] when the user dismisses the chooser.
  /// All other exceptions bubble up unchanged for the repository to map.
  Future<UserCredential> signInWithGoogle() async {
    _log.d('launching Google chooser');
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      _log.i('user cancelled Google chooser');
      throw const CancelledByUserFailure();
    }

    _log.d('fetching Google auth tokens');
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    _log.d('exchanging credential with FirebaseAuth');
    return _auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    _log.d('signing out');
    // Sign out from both providers; isolate failures so one can't strand
    // the user signed in to the other.
    try {
      await _googleSignIn.signOut();
    } catch (e, st) {
      _log.w('GoogleSignIn.signOut threw', e, st);
    }
    try {
      await _auth.signOut();
    } catch (e, st) {
      _log.w('FirebaseAuth.signOut threw', e, st);
    }
  }
}
