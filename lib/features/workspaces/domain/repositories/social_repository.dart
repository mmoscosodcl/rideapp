import 'package:rideapp/features/workspaces/domain/entities/public_profile_entity.dart';

/// Contract for the asymmetrical following/followers social graph.
abstract class SocialRepository {
  Future<void> syncPublicProfile({
    required String uid,
    required String displayName,
    String? photoUrl,
  });

  Stream<List<PublicProfileEntity>> watchPublicProfiles();

  Stream<Set<String>> watchFollowingIds(String uid);

  Stream<Set<String>> watchFollowerIds(String uid);

  Future<void> followUser({
    required String currentUid,
    required String targetUid,
  });

  Future<void> unfollowUser({
    required String currentUid,
    required String targetUid,
  });
}
