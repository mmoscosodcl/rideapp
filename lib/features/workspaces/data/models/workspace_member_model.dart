import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';

class WorkspaceMemberModel extends WorkspaceMemberEntity {
  const WorkspaceMemberModel({
    required super.uid,
    required super.displayName,
    required super.role,
    required super.invitedBy,
    super.joinedAt,
  });

  factory WorkspaceMemberModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return WorkspaceMemberModel.fromMap(
      doc.id,
      doc.data() ?? <String, dynamic>{},
    );
  }

  factory WorkspaceMemberModel.fromMap(
    String docId,
    Map<String, dynamic> data,
  ) {
    return WorkspaceMemberModel(
      uid: (data['uid'] as String?) ?? docId,
      displayName: (data['displayName'] as String?) ?? 'Member',
      role: WorkspaceRole.fromString(data['role'] as String?),
      invitedBy: (data['invitedBy'] as String?) ?? '',
      joinedAt: (data['joinedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateFirestore({String? inviteId}) {
    return <String, dynamic>{
      'uid': uid,
      'displayName': displayName,
      'role': role.firestoreValue,
      'joinedAt': FieldValue.serverTimestamp(),
      'invitedBy': invitedBy,
      if (inviteId != null) 'inviteId': inviteId,
    };
  }
}
