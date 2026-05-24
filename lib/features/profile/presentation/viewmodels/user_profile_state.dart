import '../../../../core/errors/failure.dart';
import '../../domain/entities/user_profile.dart';

/// Discriminated states for the profile controller. UI uses pattern
/// matching to render the right view without nullable-field gymnastics.
sealed class UserProfileState {
  const UserProfileState();
}

/// No user signed in — profile shouldn't render.
class UserProfileIdle extends UserProfileState {
  const UserProfileIdle();
}

/// Signed in, fetching or creating the doc.
class UserProfileLoading extends UserProfileState {
  const UserProfileLoading();
}

/// Doc loaded and being live-streamed.
class UserProfileReady extends UserProfileState {
  const UserProfileReady(this.profile);
  final UserProfile profile;
}

/// Terminal error. UI shows retry CTA.
class UserProfileFailed extends UserProfileState {
  const UserProfileFailed(this.failure);
  final Failure failure;
}
