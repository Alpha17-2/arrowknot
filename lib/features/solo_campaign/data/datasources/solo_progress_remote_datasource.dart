import 'package:cloud_firestore/cloud_firestore.dart';

/// Thin Firestore wrapper for `users/{uid}/levelProgress`.
///
/// Returns raw snapshots — DTO mapping happens one layer up.
class SoloProgressRemoteDataSource {
  SoloProgressRemoteDataSource({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _progress(String uid) =>
      _firestore.collection('users').doc(uid).collection('levelProgress');

  Stream<QuerySnapshot<Map<String, dynamic>>> watchAll(String uid) =>
      _progress(uid).snapshots();

  Future<DocumentSnapshot<Map<String, dynamic>>> fetch(
    String uid,
    int levelId,
  ) =>
      _progress(uid).doc(levelId.toString()).get();

  Future<void> create(
    String uid,
    int levelId,
    Map<String, dynamic> data,
  ) =>
      _progress(uid).doc(levelId.toString()).set(data);

  Future<void> update(
    String uid,
    int levelId,
    Map<String, dynamic> data,
  ) =>
      _progress(uid).doc(levelId.toString()).update(data);
}
