import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/auth/data/models/user_profile_model.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';

/// Firebase-backed implementation of [AuthRepository].
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  bool _googleInitialized = false;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  AuthSession? _mapUser(User? user) {
    if (user == null) return null;
    return AuthSession(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      isAnonymous: user.isAnonymous,
    );
  }

  Future<void> _ensureGoogleInitialized() async {
    if (!kIsWeb && !_googleInitialized) {
      await GoogleSignIn.instance.initialize();
      _googleInitialized = true;
    }
  }

  @override
  Stream<AuthSession?> get authStateChanges =>
      _auth.authStateChanges().map(_mapUser);

  @override
  AuthSession? get currentSession => _mapUser(_auth.currentUser);

  @override
  Future<AuthSession> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final session = _mapUser(credential.user);
      if (session == null) {
        throw const AuthFailure('Sign-in succeeded but no user session found.');
      }
      await ensureUserProfile(session);
      return session;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(
        e.message ?? 'Authentication failed (${e.code}).',
        code: e.code,
      );
    }
  }

  @override
  Future<AuthSession> registerWithEmailAndPassword({
    required String displayName,
    required String email,
    required String password,
    UserPreferences initialPreferences = const UserPreferences(),
  }) async {
    try {
      final trimmedName = displayName.trim();
      final trimmedEmail = email.trim();
      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Registration succeeded but no user found.');
      }
      await user.updateDisplayName(trimmedName);
      final session = AuthSession(
        uid: user.uid,
        email: user.email ?? trimmedEmail,
        displayName: trimmedName,
        photoUrl: user.photoURL,
        isAnonymous: user.isAnonymous,
      );
      await ensureUserProfile(
        session,
        fallbackDisplayName: trimmedName,
        initialPreferences: initialPreferences,
      );
      return session;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(
        e.message ?? 'Registration failed (${e.code}).',
        code: e.code,
      );
    }
  }

  @override
  Future<AuthSession> signInWithGoogle() async {
    try {
      final UserCredential credential;
      if (kIsWeb) {
        credential = await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        await _ensureGoogleInitialized();
        final googleUser = await GoogleSignIn.instance.authenticate();
        final googleAuth = googleUser.authentication;
        final oauthCredential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );
        credential = await _auth.signInWithCredential(oauthCredential);
      }
      final session = _mapUser(credential.user);
      if (session == null) {
        throw const AuthFailure('Google sign-in returned no user session.');
      }
      await ensureUserProfile(session);
      return session;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(
        e.message ?? 'Google sign-in failed (${e.code}).',
        code: e.code,
      );
    } catch (e) {
      if (e is Failure) rethrow;
      throw AuthFailure('Google sign-in failed: $e');
    }
  }

  @override
  Future<AuthSession> signInAnonymously() async {
    try {
      final credential = await _auth.signInAnonymously();
      final session = _mapUser(credential.user);
      if (session == null) {
        throw const AuthFailure('Guest sign-in returned no user session.');
      }
      return session;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(
        e.message ?? 'Guest sign-in failed (${e.code}).',
        code: e.code,
      );
    }
  }

  @override
  Future<void> signOut() async {
    if (!kIsWeb && _googleInitialized) {
      await GoogleSignIn.instance.signOut();
    }
    await _auth.signOut();
  }

  @override
  Stream<UserProfileEntity?> watchUserProfile(String uid) {
    return _usersRef.doc(uid).snapshots().map(
          (doc) => doc.exists ? UserProfileModel.fromFirestore(doc) : null,
        );
  }

  @override
  Future<UserProfileEntity?> getUserProfile(String uid) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return null;
    return UserProfileModel.fromFirestore(doc);
  }

  @override
  Future<void> ensureUserProfile(
    AuthSession session, {
    String? fallbackDisplayName,
    UserPreferences initialPreferences = const UserPreferences(),
  }) async {
    if (session.isAnonymous || session.email == null || session.email!.isEmpty) {
      return;
    }

    final docRef = _usersRef.doc(session.uid);
    final snapshot = await docRef.get();
    final email = session.email!.trim();
    final resolvedName = (fallbackDisplayName?.trim().isNotEmpty ?? false)
        ? fallbackDisplayName!.trim()
        : (session.displayName?.trim().isNotEmpty ?? false)
            ? session.displayName!.trim()
            : email.split('@').first;

    if (!snapshot.exists) {
      final model = UserProfileModel(
        uid: session.uid,
        email: email,
        displayName: resolvedName,
        photoUrl: session.photoUrl,
        preferences: initialPreferences,
      );
      await docRef.set(model.toCreateFirestore());
      return;
    }

    // Migrate legacy pre-Sprint-1 user document if missing Blueprint fields.
    final data = snapshot.data() ?? <String, dynamic>{};
    final needsMigration = !data.containsKey('uid') ||
        !data.containsKey('preferences') ||
        !data.containsKey('followingCount') ||
        !data.containsKey('followersCount');
    if (needsMigration) {
      final migrated = UserProfileModel.fromFirestore(snapshot);
      await docRef.update(migrated.toUpdateFirestore());
    }
  }

  @override
  Future<void> updateUserProfile({
    required UserProfileEntity currentProfile,
    required String displayName,
    int? age,
    String? location,
    String? phone,
  }) async {
    final updated = UserProfileModel.fromEntity(
      currentProfile.copyWith(
        displayName: displayName.trim().isEmpty
            ? currentProfile.displayName
            : displayName.trim(),
        age: age,
        clearAge: age == null,
        location: location?.trim().isEmpty ?? true ? null : location!.trim(),
        clearLocation: location?.trim().isEmpty ?? true,
        phone: phone?.trim().isEmpty ?? true ? null : phone!.trim(),
        clearPhone: phone?.trim().isEmpty ?? true,
      ),
    );
    await _usersRef.doc(currentProfile.uid).update(updated.toUpdateFirestore());
  }

  @override
  Future<void> updateUserPreferences({
    required UserProfileEntity currentProfile,
    required UserPreferences preferences,
  }) async {
    final updated = UserProfileModel.fromEntity(
      currentProfile.copyWith(preferences: preferences),
    );
    await _usersRef.doc(currentProfile.uid).update(updated.toUpdateFirestore());
  }
}
