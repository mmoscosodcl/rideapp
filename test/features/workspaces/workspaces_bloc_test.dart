import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_event.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_state.dart';

class MockWorkspacesRepository extends Mock implements WorkspacesRepository {}

void main() {
  late MockWorkspacesRepository repository;
  late StreamController<List<WorkspaceEntity>> workspacesController;
  late StreamController<List<WorkspaceMemberEntity>> membersController;
  late StreamController<List<WorkspaceInviteEntity>> invitesController;

  const personalWs = WorkspaceEntity(
    id: 'ws-personal',
    name: 'Personal',
    type: WorkspaceType.personal,
    ownerId: 'uid-1',
    memberIds: <String>['uid-1'],
    baseCurrency: 'USD',
    createdBy: 'uid-1',
    updatedBy: 'uid-1',
  );

  const groupWs = WorkspaceEntity(
    id: 'ws-group',
    name: 'Andes Roadtrip',
    type: WorkspaceType.group,
    ownerId: 'uid-1',
    memberIds: <String>['uid-1'],
    baseCurrency: 'CLP',
    createdBy: 'uid-1',
    updatedBy: 'uid-1',
  );

  const ownerMember = WorkspaceMemberEntity(
    uid: 'uid-1',
    displayName: 'Manuel Rider',
    role: WorkspaceRole.owner,
    invitedBy: 'uid-1',
  );

  final generatedInvite = WorkspaceInviteEntity(
    id: 'inv-1',
    workspaceId: 'ws-group',
    token: 'ABC123XYZ',
    role: WorkspaceRole.editor,
    expiresAt: DateTime(2027, 1, 3),
    createdBy: 'uid-1',
  );

  setUpAll(() {
    registerFallbackValue(WorkspaceType.group);
    registerFallbackValue(WorkspaceRole.editor);
    registerFallbackValue(personalWs);
  });

  setUp(() {
    repository = MockWorkspacesRepository();
    workspacesController = StreamController<List<WorkspaceEntity>>.broadcast();
    membersController =
        StreamController<List<WorkspaceMemberEntity>>.broadcast();
    invitesController =
        StreamController<List<WorkspaceInviteEntity>>.broadcast();

    when(
      () => repository.ensureDefaultPersonalWorkspace(
        uid: any(named: 'uid'),
        displayName: any(named: 'displayName'),
        baseCurrency: any(named: 'baseCurrency'),
      ),
    ).thenAnswer((_) async => personalWs);
    when(() => repository.watchWorkspaces('uid-1'))
        .thenAnswer((_) => workspacesController.stream);
    when(() => repository.watchMembers(any()))
        .thenAnswer((_) => membersController.stream);
    when(() => repository.watchInvites(any()))
        .thenAnswer((_) => invitesController.stream);
    when(
      () => repository.heartbeatPresence(
        workspaceId: any(named: 'workspaceId'),
        uid: any(named: 'uid'),
      ),
    ).thenAnswer((_) async {});
  });

  tearDown(() async {
    await workspacesController.close();
    await membersController.close();
    await invitesController.close();
  });

  group('WorkspacesBloc', () {
    blocTest<WorkspacesBloc, WorkspacesState>(
      'ensures personal workspace on start and loads workspace & member streams',
      build: () => WorkspacesBloc(workspacesRepository: repository),
      act: (bloc) async {
        bloc.add(
          const WorkspacesStarted(
            uid: 'uid-1',
            displayName: 'Manuel Rider',
            baseCurrency: 'USD',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        workspacesController.add([personalWs]);
        await Future<void>.delayed(Duration.zero);
        membersController.add([ownerMember]);
      },
      expect: () => [
        const WorkspacesState(
          status: WorkspacesStatus.loading,
          currentUid: 'uid-1',
        ),
        const WorkspacesState(
          status: WorkspacesStatus.loaded,
          currentUid: 'uid-1',
          workspaces: [personalWs],
          activeWorkspaceId: 'ws-personal',
        ),
        const WorkspacesState(
          status: WorkspacesStatus.loaded,
          currentUid: 'uid-1',
          workspaces: [personalWs],
          activeWorkspaceId: 'ws-personal',
          members: [ownerMember],
        ),
      ],
    );

    blocTest<WorkspacesBloc, WorkspacesState>(
      'creates a new group workspace and activates it',
      setUp: () {
        when(
          () => repository.createWorkspace(
            name: 'Andes Roadtrip',
            type: WorkspaceType.group,
            ownerUid: 'uid-1',
            ownerDisplayName: 'Manuel Rider',
            baseCurrency: 'CLP',
          ),
        ).thenAnswer((_) async => groupWs);
      },
      build: () => WorkspacesBloc(workspacesRepository: repository),
      act: (bloc) => bloc.add(
        const WorkspaceCreateRequested(
          name: 'Andes Roadtrip',
          type: WorkspaceType.group,
          ownerUid: 'uid-1',
          ownerDisplayName: 'Manuel Rider',
          baseCurrency: 'CLP',
        ),
      ),
      expect: () => [
        const WorkspacesState(isSubmitting: true),
        const WorkspacesState(
          isSubmitting: false,
          activeWorkspaceId: 'ws-group',
        ),
      ],
    );

    blocTest<WorkspacesBloc, WorkspacesState>(
      'generates invite and emits latestCreatedInvite',
      setUp: () {
        when(
          () => repository.createInvite(
            workspaceId: 'ws-group',
            createdByUid: 'uid-1',
            role: WorkspaceRole.editor,
            email: 'friend@rideapp.test',
          ),
        ).thenAnswer((_) async => generatedInvite);
      },
      build: () => WorkspacesBloc(workspacesRepository: repository),
      act: (bloc) => bloc.add(
        const WorkspaceInviteCreateRequested(
          workspaceId: 'ws-group',
          createdByUid: 'uid-1',
          role: WorkspaceRole.editor,
          email: 'friend@rideapp.test',
        ),
      ),
      expect: () => [
        const WorkspacesState(isSubmitting: true),
        WorkspacesState(
          isSubmitting: false,
          latestCreatedInvite: generatedInvite,
        ),
      ],
    );
  });
}
