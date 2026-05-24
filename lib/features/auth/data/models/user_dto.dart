import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/app_user.dart';

/// Maps Firebase's [User] to the domain [AppUser].
///
/// Lives in the data layer so the domain stays Firebase-free.
class UserDto {
  const UserDto._();

  static AppUser? fromFirebase(User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }
}
