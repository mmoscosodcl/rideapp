import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/attention_center/domain/entities/audit_entry_entity.dart';
import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';
import 'package:rideapp/features/attention_center/domain/repositories/attention_center_repository.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_bloc.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_event.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_state.dart';
import 'package:rideapp/features/attention_center/presentation/screens/attention_center_screen.dart';
import 'package:rideapp/features/attention_center/presentation/screens/audit_trail_screen.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_event.dart';

class MockAttentionCenterRepository extends Mock
    implements AttentionCenterRepository {}

class MockWorkspacesRepository extends Mock implements WorkspacesRepository {}

void main() {
  final sampleAlerts = <NotificationItemEntity>[
    NotificationItemEntity(
      id: 'n1',
      uid: 'u1',
      title: 'Budget Exceeded: Global',
      body: 'Andes Roadtrip reached 110% of USD 100.00.',
      type: NotificationType.budgetAlert,
      workspaceId: 'ws-andes',
      deepLinkRoute: '/budgets',
      isRead: false,
      receivedAt: DateTime(2026, 12, 28, 12, 0),
    ),
    NotificationItemEntity(
      id: 'n2',
      uid: 'u1',
      title: 'New Follower',
      body: 'Camila Trails started following you.',
      type: NotificationType.newFollower,
      deepLinkRoute: '/community',
      isRead: true,
      receivedAt: DateTime(2026, 12, 28, 11, 0),
    ),
  ];

  final sampleAudit = <AuditEntryEntity>[
    AuditEntryEntity(
      id: 'a1',
      workspaceId: 'ws-andes',
      entityCollection: 'scores',
      entityId: 'sc1',
      operation: AuditOperation.create,
      performedBy: 'u1',
      timestamp: DateTime(2026, 12, 28, 13, 0),
      summary: 'Cajon del Maipo Climb (9.4/10)',
      version: 1,
      isServerLedger: false,
    ),
    AuditEntryEntity(
      id: 'a2',
      workspaceId: 'ws-andes',
      entityCollection: 'scores',
      entityId: 'sc2',
      operation: AuditOperation.softDelete,
      performedBy: 'u1',
      timestamp: DateTime(2026, 12, 28, 12, 50),
      summary: 'Quick Bisect Test (8.5/10)',
      version: 2,
      isServerLedger: false,
    ),
  ];

  group('NotificationsBloc', () {
    late MockAttentionCenterRepository repo;
    late StreamController<List<NotificationItemEntity>> ctrl;

    setUp(() {
      repo = MockAttentionCenterRepository();
      ctrl = StreamController<List<NotificationItemEntity>>.broadcast();
      when(() => repo.watchNotifications('u1')).thenAnswer((_) => ctrl.stream);
      when(
        () => repo.markAsRead(
          uid: any(named: 'uid'),
          notificationId: any(named: 'notificationId'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => repo.markAllAsRead(
          uid: any(named: 'uid'),
          unreadItems: any(named: 'unreadItems'),
        ),
      ).thenAnswer((_) async {});
    });

    tearDown(() async => ctrl.close());

    blocTest<NotificationsBloc, NotificationsState>(
      'computes unreadCount, filters by category, and marks notifications read',
      build: () => NotificationsBloc(repository: repo),
      act: (bloc) async {
        bloc.add(const NotificationsStarted('u1'));
        await Future<void>.delayed(Duration.zero);
        ctrl.add(sampleAlerts);
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const NotificationsFilterChanged(NotificationCategoryFilter.budgets),
        );
        bloc.add(const NotificationMarkedRead('n1'));
        bloc.add(const NotificationsMarkedAllRead());
      },
      verify: (bloc) {
        expect(bloc.state.unreadCount, 1);
        expect(bloc.state.filteredItems.length, 1);
        expect(bloc.state.filteredItems.single.id, 'n1');
        verify(() => repo.markAsRead(uid: 'u1', notificationId: 'n1')).called(1);
        verify(
          () => repo.markAllAsRead(uid: 'u1', unreadItems: [sampleAlerts.first]),
        ).called(1);
      },
    );
  });

  group('AttentionCenterScreen & AuditTrailScreen widgets', () {
    testWidgets('AttentionCenterScreen displays unread badge and filters alerts',
        (tester) async {
      final repo = MockAttentionCenterRepository();
      when(() => repo.watchNotifications('u1')).thenAnswer(
        (_) => Stream<List<NotificationItemEntity>>.value(sampleAlerts),
      );

      await tester.pumpWidget(
        BlocProvider<NotificationsBloc>(
          create: (_) =>
              NotificationsBloc(repository: repo)..add(const NotificationsStarted('u1')),
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: AttentionCenterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Attention Center'), findsOneWidget);
      expect(find.text('1 unread'), findsOneWidget);
      expect(find.text('Budget Exceeded: Global'), findsOneWidget);
      expect(find.text('New Follower'), findsOneWidget);

      await tester.tap(find.text('Social'));
      await tester.pumpAndSettle();
      expect(find.text('New Follower'), findsOneWidget);
      expect(find.text('Budget Exceeded: Global'), findsNothing);
    });

    testWidgets('AuditTrailScreen displays CREATE and SOFT_DELETE timeline entries',
        (tester) async {
      final attentionRepo = MockAttentionCenterRepository();
      final wsRepo = MockWorkspacesRepository();
      const ws = WorkspaceEntity(
        id: 'ws-andes',
        name: 'Andes Roadtrip',
        type: WorkspaceType.group,
        ownerId: 'u1',
        memberIds: ['u1'],
        baseCurrency: 'USD',
        createdBy: 'u1',
        updatedBy: 'u1',
      );
      when(() => attentionRepo.watchServerAuditLogs('ws-andes'))
          .thenAnswer((_) => Stream<List<AuditEntryEntity>>.value(const []));
      when(() => attentionRepo.loadEmbeddedAuditEntries('ws-andes'))
          .thenAnswer((_) async => sampleAudit);
      when(
        () => wsRepo.ensureDefaultPersonalWorkspace(
          uid: any(named: 'uid'),
          displayName: any(named: 'displayName'),
          baseCurrency: any(named: 'baseCurrency'),
        ),
      ).thenAnswer((_) async => ws);
      when(() => wsRepo.watchWorkspaces(any()))
          .thenAnswer((_) => Stream<List<WorkspaceEntity>>.value([ws]));
      when(() => wsRepo.watchMembers(any())).thenAnswer(
        (_) => Stream<List<WorkspaceMemberEntity>>.value(const [
          WorkspaceMemberEntity(
            uid: 'u1',
            displayName: 'Manuel Rider',
            role: WorkspaceRole.owner,
            invitedBy: 'u1',
          ),
        ]),
      );
      when(() => wsRepo.watchInvites(any()))
          .thenAnswer((_) => Stream<List<WorkspaceInviteEntity>>.value(const []));

      await tester.pumpWidget(
        RepositoryProvider<AttentionCenterRepository>.value(
          value: attentionRepo,
          child: BlocProvider<WorkspacesBloc>(
            create: (_) => WorkspacesBloc(workspacesRepository: wsRepo)
              ..add(
                const WorkspacesStarted(
                  uid: 'u1',
                  displayName: 'Manuel Rider',
                  baseCurrency: 'USD',
                ),
              ),
            child: const MaterialApp(
              locale: Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: AuditTrailScreen(workspaceId: 'ws-andes'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Workspace Audit Trail'), findsOneWidget);
      expect(find.text('Cajon del Maipo Climb (9.4/10)'), findsOneWidget);
      expect(find.text('CREATE'), findsOneWidget);
      expect(find.text('SOFT_DELETE'), findsOneWidget);
    });
  });
}
