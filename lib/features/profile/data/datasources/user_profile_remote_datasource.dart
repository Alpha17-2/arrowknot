import 'package:cloud_firestore/cloud_firestore.dart';

/// Thin wrapper over the `users/{uid}` Firestore document. Pure I/O —
/// JSON in, JSON out. Mapping to/from [UserProfile] happens in the DTO
/// layer.
class UserProfileRemoteDataSource {
  UserProfileRemoteDataSource({required FirebaseFirestore firestore})
      : _users = firestore.collection('users');

  final CollectionReference<Map<String, dynamic>> _users;

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchDoc(String uid) =>
      _users.doc(uid).snapshots();

  Future<DocumentSnapshot<Map<String, dynamic>>> fetchDoc(String uid) =>
      _users.doc(uid).get();

  Future<void> createDoc(String uid, Map<String, dynamic> data) =>
      _users.doc(uid).set(data);

  Future<void> touchLastSeen(String uid) =>
      _users.doc(uid).update({'lastSeenAt': FieldValue.serverTimestamp()});
}
