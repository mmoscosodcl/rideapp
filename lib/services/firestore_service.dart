import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/entity/content.dart';

/// Type-safe model for documents in `users/{userId}`.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.age,
    this.location,
    this.phone,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final int? age;
  final String? location;
  final String? phone;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserProfile(
      uid: doc.id,
      displayName: data['displayName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      age: data['age'] as int?,
      location: data['location'] as String?,
      phone: data['phone'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateFirestore() {
    return <String, dynamic>{
      'displayName': displayName,
      'email': email,
      if (age != null) 'age': age,
      if (location != null) 'location': location,
      if (phone != null) 'phone': phone,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateFirestore() {
    return <String, dynamic>{
      'displayName': displayName,
      'email': email,
      'age': age,
      'location': location,
      'phone': phone,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

/// Type-safe model for documents in `contents/{contentId}`.
class ContentDocument {
  const ContentDocument({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.description,
    required this.imagePath,
    required this.like,
    required this.comments,
    required this.likes,
    required this.people,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String title;
  final String subtitle;
  final String date;
  final String description;
  final String imagePath;
  final bool like;
  final int comments;
  final int likes;
  final int people;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ContentDocument.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return ContentDocument(
      id: doc.id,
      ownerId: data['ownerId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      subtitle: data['subtitle'] as String? ?? '',
      date: data['date'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imagePath: data['imagePath'] as String? ?? '',
      like: data['like'] as bool? ?? false,
      comments: data['comments'] as int? ?? 0,
      likes: data['likes'] as int? ?? 0,
      people: data['people'] as int? ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateFirestore() {
    return <String, dynamic>{
      'ownerId': ownerId,
      'title': title,
      'subtitle': subtitle,
      'date': date,
      'description': description,
      'imagePath': imagePath,
      'like': like,
      'comments': comments,
      'likes': likes,
      'people': people,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateFirestore() {
    return <String, dynamic>{
      'title': title,
      'subtitle': subtitle,
      'date': date,
      'description': description,
      'imagePath': imagePath,
      'like': like,
      'comments': comments,
      'likes': likes,
      'people': people,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Content toEntity() {
    return Content(
      title: title,
      subtitle: subtitle,
      date: date,
      description: description,
      imagePath: imagePath,
      like: like,
      comments: comments,
      likes: likes,
      people: people,
    );
  }
}

/// Service layer for Cloud Firestore (`(default)` Standard database).
class FirestoreService {
  FirestoreService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _db.collection('users');

  CollectionReference<Map<String, dynamic>> get _contentsRef =>
      _db.collection('contents');

  // --- User Profiles (`users/{userId}`) ---

  Future<UserProfile?> getUserProfile(String uid) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromFirestore(doc);
  }

  Stream<UserProfile?> watchUserProfile(String uid) {
    return _usersRef.doc(uid).snapshots().map(
          (doc) => doc.exists ? UserProfile.fromFirestore(doc) : null,
        );
  }

  Future<void> createUserProfile(UserProfile profile) {
    return _usersRef.doc(profile.uid).set(profile.toCreateFirestore());
  }

  Future<void> updateUserProfile(UserProfile profile) {
    return _usersRef.doc(profile.uid).update(profile.toUpdateFirestore());
  }

  Future<void> deleteUserProfile(String uid) {
    return _usersRef.doc(uid).delete();
  }

  // --- Contents (`contents/{contentId}`) ---

  Stream<List<ContentDocument>> watchContents() {
    return _contentsRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(ContentDocument.fromFirestore).toList(),
        );
  }

  Stream<List<ContentDocument>> watchUserContents(String ownerId) {
    return _contentsRef
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs.map(ContentDocument.fromFirestore).toList();
      items.sort(
        (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
      );
      return items;
    });
  }

  Future<DocumentReference<Map<String, dynamic>>> createContent(
    ContentDocument content,
  ) {
    return _contentsRef.add(content.toCreateFirestore());
  }

  Future<void> updateContent(ContentDocument content) {
    return _contentsRef.doc(content.id).update(content.toUpdateFirestore());
  }

  Future<void> deleteContent(String id) {
    return _contentsRef.doc(id).delete();
  }
}
