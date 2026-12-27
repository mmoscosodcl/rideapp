import 'package:equatable/equatable.dart';

/// Non-PII public rider summary stored in `public_profiles/{uid}` for
/// Social Graph discovery without exposing email, phone, or FCM tokens.
class PublicProfileEntity extends Equatable {
  const PublicProfileEntity({
    required this.uid,
    required this.displayName,
    this.photoUrl,
    this.bio,
    this.updatedAt,
  });

  final String uid;
  final String displayName;
  final String? photoUrl;
  final String? bio;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [uid, displayName, photoUrl, bio, updatedAt];
}
