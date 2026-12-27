import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/workspaces/domain/entities/public_profile_entity.dart';

class PublicProfileModel extends PublicProfileEntity {
  const PublicProfileModel({
    required super.uid,
    required super.displayName,
    super.photoUrl,
    super.bio,
    super.updatedAt,
  });

  factory PublicProfileModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return PublicProfileModel(
      uid: (data['uid'] as String?) ?? doc.id,
      displayName: (data['displayName'] as String?) ?? 'Rider',
      photoUrl: data['photoUrl'] as String?,
      bio: data['bio'] as String?,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toUpsertFirestore() {
    return <String, dynamic>{
      'uid': uid,
      'displayName': displayName,
      if (photoUrl != null && photoUrl!.isNotEmpty) 'photoUrl': photoUrl,
      if (bio != null && bio!.isNotEmpty) 'bio': bio,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
