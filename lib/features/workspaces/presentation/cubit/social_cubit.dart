import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/features/workspaces/domain/entities/public_profile_entity.dart';
import 'package:rideapp/features/workspaces/domain/repositories/social_repository.dart';

class SocialState extends Equatable {
  const SocialState({
    this.currentUid,
    this.profiles = const <PublicProfileEntity>[],
    this.followingIds = const <String>{},
    this.followerIds = const <String>{},
    this.isLoading = false,
    this.errorMessage,
  });

  final String? currentUid;
  final List<PublicProfileEntity> profiles;
  final Set<String> followingIds;
  final Set<String> followerIds;
  final bool isLoading;
  final String? errorMessage;

  List<PublicProfileEntity> get discoverableRiders => profiles
      .where((p) => p.uid != currentUid)
      .toList(growable: false);

  bool isFollowing(String targetUid) => followingIds.contains(targetUid);

  SocialState copyWith({
    String? currentUid,
    bool clearCurrentUid = false,
    List<PublicProfileEntity>? profiles,
    Set<String>? followingIds,
    Set<String>? followerIds,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SocialState(
      currentUid: clearCurrentUid ? null : (currentUid ?? this.currentUid),
      profiles: profiles ?? this.profiles,
      followingIds: followingIds ?? this.followingIds,
      followerIds: followerIds ?? this.followerIds,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        currentUid,
        profiles,
        followingIds,
        followerIds,
        isLoading,
        errorMessage,
      ];
}

class SocialCubit extends Cubit<SocialState> {
  SocialCubit({required SocialRepository socialRepository})
      : _repository = socialRepository,
        super(const SocialState());

  final SocialRepository _repository;
  StreamSubscription<List<PublicProfileEntity>>? _profilesSub;
  StreamSubscription<Set<String>>? _followingSub;
  StreamSubscription<Set<String>>? _followersSub;

  Future<void> start({
    required String uid,
    required String displayName,
    String? photoUrl,
  }) async {
    emit(state.copyWith(currentUid: uid, isLoading: true, clearError: true));
    await _cancelSubscriptions();

    try {
      await _repository.syncPublicProfile(
        uid: uid,
        displayName: displayName,
        photoUrl: photoUrl,
      );
    } catch (_) {
      // Non-fatal if offline; Firestore cache/sync will catch up.
    }

    _profilesSub = _repository.watchPublicProfiles().listen(
          (profiles) => emit(state.copyWith(profiles: profiles, isLoading: false)),
          onError: (Object e) =>
              emit(state.copyWith(isLoading: false, errorMessage: '$e')),
        );
    _followingSub = _repository.watchFollowingIds(uid).listen(
          (ids) => emit(state.copyWith(followingIds: ids)),
          onError: (_) {},
        );
    _followersSub = _repository.watchFollowerIds(uid).listen(
          (ids) => emit(state.copyWith(followerIds: ids)),
          onError: (_) {},
        );
  }

  Future<void> toggleFollow(String targetUid) async {
    final currentUid = state.currentUid;
    if (currentUid == null || currentUid == targetUid) return;
    try {
      if (state.isFollowing(targetUid)) {
        await _repository.unfollowUser(
          currentUid: currentUid,
          targetUid: targetUid,
        );
      } else {
        await _repository.followUser(
          currentUid: currentUid,
          targetUid: targetUid,
        );
      }
    } catch (e) {
      emit(state.copyWith(errorMessage: '$e'));
    }
  }

  Future<void> clear() async {
    await _cancelSubscriptions();
    emit(const SocialState());
  }

  Future<void> _cancelSubscriptions() async {
    await _profilesSub?.cancel();
    await _followingSub?.cancel();
    await _followersSub?.cancel();
    _profilesSub = null;
    _followingSub = null;
    _followersSub = null;
  }

  @override
  Future<void> close() async {
    await _cancelSubscriptions();
    return super.close();
  }
}
