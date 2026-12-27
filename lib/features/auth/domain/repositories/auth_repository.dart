import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';

/// Contract for authentication and `users/{uid}` profile persistence.
abstract class AuthRepository {
  Stream<AuthSession?> get authStateChanges;

  AuthSession? get currentSession;

  Future<AuthSession> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<AuthSession> registerWithEmailAndPassword({
    required String displayName,
    required String email,
    required String password,
    UserPreferences initialPreferences = const UserPreferences(),
  });

  Future<AuthSession> signInWithGoogle();

  Future<AuthSession> signInAnonymously();

  Future<void> signOut();

  Stream<UserProfileEntity?> watchUserProfile(String uid);

  Future<UserProfileEntity?> getUserProfile(String uid);

  Future<void> ensureUserProfile(
    AuthSession session, {
    String? fallbackDisplayName,
    UserPreferences initialPreferences = const UserPreferences(),
  });

  Future<void> updateUserProfile({
    required UserProfileEntity currentProfile,
    required String displayName,
    int? age,
    String? location,
    String? phone,
  });

  Future<void> updateUserPreferences({
    required UserProfileEntity currentProfile,
    required UserPreferences preferences,
  });
}
