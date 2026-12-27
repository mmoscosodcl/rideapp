import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/workspaces/data/models/public_profile_model.dart';
import 'package:rideapp/features/workspaces/domain/entities/public_profile_entity.dart';
import 'package:rideapp/features/workspaces/domain/repositories/social_repository.dart';

class FirebaseSocialRepository implements SocialRepository {
  FirebaseSocialRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _publicProfilesRef =>
      _firestore.collection('public_profiles');

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  @override
  Future<void> syncPublicProfile({
    required String uid,
    required String displayName,
    String? photoUrl,
  }) async {
    final model = PublicProfileModel(
      uid: uid,
      displayName: displayName.trim().isEmpty ? 'Rider' : displayName.trim(),
      photoUrl: photoUrl,
    );
    await _publicProfilesRef.doc(uid).set(
          model.toUpsertFirestore(),
          SetOptions(merge: true),
        );
  }

  @override
  Stream<List<PublicProfileEntity>> watchPublicProfiles() {
    return _publicProfilesRef.snapshots().map((snapshot) {
      final list =
          snapshot.docs.map(PublicProfileModel.fromFirestore).toList();
      list.sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
      return list;
    });
  }

  @override
  Stream<Set<String>> watchFollowingIds(String uid) {
    return _usersRef
        .doc(uid)
        .collection('following')
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toSet());
  }

  @override
  Stream<Set<String>> watchFollowerIds(String uid) {
    return _usersRef
        .doc(uid)
        .collection('followers')
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toSet());
  }

  @override
  Future<void> followUser({
    required String currentUid,
    required String targetUid,
  }) async {
    if (currentUid == targetUid) {
      throw const ValidationFailure('You cannot follow yourself.');
    }
    final batch = _firestore.batch();
    batch.set(
      _usersRef.doc(currentUid).collection('following').doc(targetUid),
      <String, dynamic>{
        'targetUid': targetUid,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
    batch.set(
      _usersRef.doc(targetUid).collection('followers').doc(currentUid),
      <String, dynamic>{
        'followerUid': currentUid,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
    await batch.commit();
  }

  @override
  Future<void> unfollowUser({
    required String currentUid,
    required String targetUid,
  }) async {
    final batch = _firestore.batch();
    batch.delete(
      _usersRef.doc(currentUid).collection('following').doc(targetUid),
    );
    batch.delete(
      _usersRef.doc(targetUid).collection('followers').doc(currentUid),
    );
    await batch.commit();
  }
}
