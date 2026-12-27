import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/features/workspaces/data/models/workspace_model.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';

void main() {
  group('WorkspaceModel & Embedded Audit Fields', () {
    test('toCreateFirestore initializes version=1, isDeleted=false, and server timestamps',
        () {
      const model = WorkspaceModel(
        id: 'ws-1',
        name: 'Andes Roadtrip',
        type: WorkspaceType.group,
        ownerId: 'uid-1',
        memberIds: <String>['uid-1'],
        baseCurrency: 'CLP',
        createdBy: 'uid-1',
        updatedBy: 'uid-1',
      );

      final map = model.toCreateFirestore();
      expect(map['id'], 'ws-1');
      expect(map['type'], 'group');
      expect(map['baseCurrency'], 'CLP');
      expect(map['version'], 1);
      expect(map['isDeleted'], isFalse);
      expect(map['deletedAt'], isNull);
      expect(map['deletedBy'], isNull);
      expect(map['createdAt'], isA<FieldValue>());
      expect(map['updatedAt'], isA<FieldValue>());
    });

    test('toSoftDeleteFirestore increments version and sets soft-delete fields',
        () {
      const workspace = WorkspaceEntity(
        id: 'ws-1',
        name: 'Andes Roadtrip',
        type: WorkspaceType.group,
        ownerId: 'uid-1',
        memberIds: <String>['uid-1'],
        baseCurrency: 'CLP',
        createdBy: 'uid-1',
        updatedBy: 'uid-1',
        version: 3,
      );

      final payload = WorkspaceModel.toSoftDeleteFirestore(
        workspace: workspace,
        actorUid: 'uid-1',
      );
      expect(payload['isDeleted'], isTrue);
      expect(payload['deletedBy'], 'uid-1');
      expect(payload['deletedAt'], isA<FieldValue>());
      expect(payload['updatedBy'], 'uid-1');
      expect(payload['updatedAt'], isA<FieldValue>());
      expect(payload['version'], 4);
    });

    test('onlineEditorUids returns only editors active within 5-minute window',
        () {
      final now = DateTime(2026, 12, 27, 20, 0);
      final workspace = WorkspaceEntity(
        id: 'ws-1',
        name: 'Family',
        type: WorkspaceType.family,
        ownerId: 'uid-1',
        memberIds: const <String>['uid-1', 'uid-2'],
        baseCurrency: 'USD',
        activeEditors: <String, DateTime>{
          'uid-1': now.subtract(const Duration(minutes: 2)),
          'uid-2': now.subtract(const Duration(minutes: 12)),
        },
        createdBy: 'uid-1',
        updatedBy: 'uid-1',
      );

      expect(workspace.onlineEditorUids(now: now), <String>['uid-1']);
    });
  });

  group('WorkspaceInviteEntity', () {
    test('builds deep link and validates expiry/acceptance', () {
      final now = DateTime(2026, 12, 27, 20, 0);
      final validInvite = WorkspaceInviteEntity(
        id: 'inv-42',
        workspaceId: 'ws-99',
        token: 'TOKEN123',
        role: WorkspaceRole.editor,
        expiresAt: now.add(const Duration(days: 7)),
        createdBy: 'uid-1',
      );

      expect(validInvite.isValid(now: now), isTrue);
      expect(
        validInvite.inviteDeepLink,
        'https://rideapp-mmoscoso.web.app/workspaces/ws-99/join?inviteId=inv-42&token=TOKEN123',
      );

      final expiredInvite = WorkspaceInviteEntity(
        id: 'inv-43',
        workspaceId: 'ws-99',
        token: 'EXPIRED',
        role: WorkspaceRole.viewer,
        expiresAt: now.subtract(const Duration(minutes: 1)),
        createdBy: 'uid-1',
      );
      expect(expiredInvite.isExpired(now: now), isTrue);
      expect(expiredInvite.isValid(now: now), isFalse);
    });
  });
}
