import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';

class WorkspaceInviteModel extends WorkspaceInviteEntity {
  const WorkspaceInviteModel({
    required super.id,
    required super.workspaceId,
    required super.token,
    required super.role,
    required super.expiresAt,
    required super.createdBy,
    super.email,
    super.acceptedAt,
    super.acceptedBy,
    super.createdAt,
  });

  factory WorkspaceInviteModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return WorkspaceInviteModel.fromMap(
      doc.id,
      doc.data() ?? <String, dynamic>{},
    );
  }

  factory WorkspaceInviteModel.fromMap(
    String docId,
    Map<String, dynamic> data,
  ) {
    return WorkspaceInviteModel(
      id: (data['id'] as String?) ?? docId,
      workspaceId: (data['workspaceId'] as String?) ?? '',
      email: data['email'] as String?,
      token: (data['token'] as String?) ?? '',
      role: WorkspaceRole.fromString(data['role'] as String?),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0),
      acceptedAt: (data['acceptedAt'] as Timestamp?)?.toDate(),
      acceptedBy: data['acceptedBy'] as String?,
      createdBy: (data['createdBy'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateFirestore() {
    return <String, dynamic>{
      'id': id,
      'workspaceId': workspaceId,
      'email': email,
      'token': token,
      'role': role.firestoreValue,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'acceptedAt': null,
      'acceptedBy': null,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
