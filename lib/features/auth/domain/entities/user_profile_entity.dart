import 'package:equatable/equatable.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';

/// Lightweight authenticated session decoupled from FirebaseAuth's `User`.
class AuthSession extends Equatable {
  const AuthSession({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.isAnonymous = false,
  });

  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool isAnonymous;

  @override
  List<Object?> get props => [uid, email, displayName, photoUrl, isAnonymous];
}

/// Domain entity representing `users/{uid}` from Blueprint Section 3.
class UserProfileEntity extends Equatable {
  const UserProfileEntity({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.fcmTokens = const <String>[],
    this.preferences = const UserPreferences(),
    this.followingCount = 0,
    this.followersCount = 0,
    this.age,
    this.location,
    this.phone,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final List<String> fcmTokens;
  final UserPreferences preferences;
  final int followingCount;
  final int followersCount;
  final int? age;
  final String? location;
  final String? phone;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserProfileEntity copyWith({
    String? displayName,
    String? email,
    String? photoUrl,
    List<String>? fcmTokens,
    UserPreferences? preferences,
    int? followingCount,
    int? followersCount,
    int? age,
    bool clearAge = false,
    String? location,
    bool clearLocation = false,
    String? phone,
    bool clearPhone = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfileEntity(
      uid: uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      fcmTokens: fcmTokens ?? this.fcmTokens,
      preferences: preferences ?? this.preferences,
      followingCount: followingCount ?? this.followingCount,
      followersCount: followersCount ?? this.followersCount,
      age: clearAge ? null : (age ?? this.age),
      location: clearLocation ? null : (location ?? this.location),
      phone: clearPhone ? null : (phone ?? this.phone),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        uid,
        email,
        displayName,
        photoUrl,
        fcmTokens,
        preferences,
        followingCount,
        followersCount,
        age,
        location,
        phone,
        createdAt,
        updatedAt,
      ];
}
