import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';

/// Firestore DTO mapping for `users/{uid}`.
class UserProfileModel extends UserProfileEntity {
  const UserProfileModel({
    required super.uid,
    required super.email,
    required super.displayName,
    super.photoUrl,
    super.fcmTokens,
    super.preferences,
    super.followingCount,
    super.followersCount,
    super.age,
    super.location,
    super.phone,
    super.createdAt,
    super.updatedAt,
  });

  factory UserProfileModel.fromEntity(UserProfileEntity entity) {
    return UserProfileModel(
      uid: entity.uid,
      email: entity.email,
      displayName: entity.displayName,
      photoUrl: entity.photoUrl,
      fcmTokens: entity.fcmTokens,
      preferences: entity.preferences,
      followingCount: entity.followingCount,
      followersCount: entity.followersCount,
      age: entity.age,
      location: entity.location,
      phone: entity.phone,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory UserProfileModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserProfileModel.fromMap(doc.id, data);
  }

  factory UserProfileModel.fromMap(String docId, Map<String, dynamic> data) {
    final rawTokens = data['fcmTokens'];
    final tokens = rawTokens is List
        ? rawTokens.whereType<String>().toList(growable: false)
        : const <String>[];

    final rawPrefs = data['preferences'];
    final prefsMap = rawPrefs is Map
        ? Map<String, dynamic>.from(rawPrefs)
        : null;

    return UserProfileModel(
      uid: (data['uid'] as String?) ?? docId,
      email: (data['email'] as String?) ?? '',
      displayName: (data['displayName'] as String?) ?? '',
      photoUrl: data['photoUrl'] as String?,
      fcmTokens: tokens,
      preferences: UserPreferences.fromMap(prefsMap),
      followingCount: (data['followingCount'] as num?)?.toInt() ?? 0,
      followersCount: (data['followersCount'] as num?)?.toInt() ?? 0,
      age: (data['age'] as num?)?.toInt(),
      location: data['location'] as String?,
      phone: data['phone'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Payload for creating a brand-new `users/{uid}` document.
  Map<String, dynamic> toCreateFirestore() {
    return <String, dynamic>{
      'uid': uid,
      'email': email,
      'displayName': displayName,
      if (photoUrl != null && photoUrl!.isNotEmpty) 'photoUrl': photoUrl,
      'fcmTokens': fcmTokens,
      'preferences': preferences.toMap(),
      'followingCount': 0,
      'followersCount': 0,
      if (age != null) 'age': age,
      if (location != null) 'location': location,
      if (phone != null) 'phone': phone,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Full schema-safe payload for updating an existing `users/{uid}` document
  /// (also migrates pre-Sprint-1 docs that lacked `uid`/`preferences`/counts).
  Map<String, dynamic> toUpdateFirestore() {
    return <String, dynamic>{
      'uid': uid,
      'email': email,
      'displayName': displayName,
      if (photoUrl != null && photoUrl!.isNotEmpty) 'photoUrl': photoUrl,
      'fcmTokens': fcmTokens,
      'preferences': preferences.toMap(),
      'followingCount': followingCount,
      'followersCount': followersCount,
      'age': age,
      'location': location,
      'phone': phone,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
