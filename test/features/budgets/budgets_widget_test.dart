import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/core/services/sync_queue_bloc.dart';
import 'package:rideapp/core/services/sync_queue_service.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';
import 'package:rideapp/features/budgets/domain/repositories/budgets_repository.dart';
import 'package:rideapp/features/budgets/domain/services/debt_simplifier.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_bloc.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_event.dart';
import 'package:rideapp/features/budgets/presentation/screens/add_expense_screen.dart';
import 'package:rideapp/features/budgets/presentation/screens/budgets_ledger_screen.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_event.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockWorkspacesRepository extends Mock implements WorkspacesRepository {}

class MockBudgetsRepository extends Mock implements BudgetsRepository {}

void main() {
  late MockAuthRepository authRepo;
  late MockWorkspacesRepository wsRepo;
  late MockBudgetsRepository budgetsRepo;

  const session = AuthSession(
    uid: 'u-manuel',
    email: 'rider.demo@rideapp.test',
    displayName: 'Manuel Rider',
  );

  const ws = WorkspaceEntity(
    id: 'ws-andes',
    name: 'Andes Roadtrip',
    type: WorkspaceType.group,
    ownerId: 'u-manuel',
    memberIds: ['u-manuel', 'u-camila'],
    baseCurrency: 'USD',
    createdBy: 'u-manuel',
    updatedBy: 'u-manuel',
  );

  const members = [
    WorkspaceMemberEntity(
      uid: 'u-manuel',
      displayName: 'Manuel Rider',
      role: WorkspaceRole.owner,
      invitedBy: 'u-manuel',
    ),
    WorkspaceMemberEntity(
      uid: 'u-camila',
      displayName: 'Camila Trails',
      role: WorkspaceRole.editor,
      invitedBy: 'u-manuel',
    ),
  ];

  const categories = [
    WorkspaceCategoryEntity(
      id: 'cat-fuel',
      workspaceId: 'ws-andes',
      name: 'Fuel & Rides',
      icon: 'local_gas_station',
      colorHex: '#1E88E5',
      createdBy: 'u-manuel',
    ),
  ];

  const budget = BudgetEntity(
    id: 'b-fuel',
    workspaceId: 'ws-andes',
    categoryId: 'cat-fuel',
    monthlyCap: 100.0,
    currency: 'USD',
    alertThresholdPercentage: 0.85,
    period: '2026-12',
    createdBy: 'u-manuel',
    updatedBy: 'u-manuel',
  );

  final expense = ExpenseEntity(
    id: 'e-1',
    workspaceId: 'ws-andes',
    description: 'Fuel Refill Andes',
    paidByUid: 'u-manuel',
    originalAmount: 90.0,
    originalCurrency: 'USD',
    exchangeRateAtEntry: 1.0,
    baseCurrencyAmount: 90.0,
    splitType: SplitType.percentage,
    splits: const [
      ExpenseSplit(uid: 'u-manuel', amount: 54.0, percentage: 60),
      ExpenseSplit(uid: 'u-camila', amount: 36.0, percentage: 40),
    ],
    categoryId: 'cat-fuel',
    expenseDate: DateTime(2026, 12, 12),
    createdBy: 'u-manuel',
    updatedBy: 'u-manuel',
  );

  setUp(() {
    authRepo = MockAuthRepository();
    wsRepo = MockWorkspacesRepository();
    budgetsRepo = MockBudgetsRepository();

    when(() => authRepo.authStateChanges)
        .thenAnswer((_) => Stream<AuthSession?>.value(session));
    when(() => authRepo.watchUserProfile(any()))
        .thenAnswer((_) => const Stream.empty());
    when(
      () => wsRepo.ensureDefaultPersonalWorkspace(
        uid: any(named: 'uid'),
        displayName: any(named: 'displayName'),
        baseCurrency: any(named: 'baseCurrency'),
      ),
    ).thenAnswer((_) async => ws);
    when(() => wsRepo.watchWorkspaces(any()))
        .thenAnswer((_) => Stream<List<WorkspaceEntity>>.value([ws]));
    when(() => wsRepo.watchMembers('ws-andes'))
        .thenAnswer((_) => Stream<List<WorkspaceMemberEntity>>.value(members));
    when(() => wsRepo.watchInvites('ws-andes')).thenAnswer(
      (_) => Stream<List<WorkspaceInviteEntity>>.value(const []),
    );

    when(() => budgetsRepo.watchCategories('ws-andes'))
        .thenAnswer((_) => Stream<List<WorkspaceCategoryEntity>>.value(categories));
    when(() => budgetsRepo.watchBudgets('ws-andes'))
        .thenAnswer((_) => Stream<List<BudgetEntity>>.value([budget]));
    when(() => budgetsRepo.watchExpenses('ws-andes'))
        .thenAnswer((_) => Stream<List<ExpenseEntity>>.value([expense]));
    when(() => budgetsRepo.watchSettlements('ws-andes'))
        .thenAnswer((_) => Stream<List<SettlementEntity>>.value(const []));
  });

  Widget wrapWithProviders(Widget child) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => AuthBloc(authRepository: authRepo)
            ..emit(
              const AuthState(
                status: AuthStatus.authenticated,
                session: session,
              ),
            ),
        ),
        BlocProvider<WorkspacesBloc>(
          create: (_) => WorkspacesBloc(workspacesRepository: wsRepo)
            ..add(
              const WorkspacesStarted(
                uid: 'u-manuel',
                displayName: 'Manuel Rider',
                baseCurrency: 'USD',
              ),
            ),
        ),
        BlocProvider<BudgetsBloc>(
          create: (_) => BudgetsBloc(
            budgetsRepository: budgetsRepo,
            debtRunner: (req) async => simplifyWorkspaceDebts(req),
            initialPeriod: '2026-12',
          )..add(const BudgetsWorkspaceSubscribed('ws-andes')),
        ),
        BlocProvider<SyncQueueBloc>(
          create: (_) => SyncQueueBloc(queueService: SyncQueueService()),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: child,
      ),
    );
  }

  testWidgets(
      'BudgetsLedgerScreen renders 85% alert, expense list, and simplified debts',
      (tester) async {
    await tester.pumpWidget(wrapWithProviders(const BudgetsLedgerScreen()));
    await tester.pumpAndSettle();

    // Budgets tab: 90 / 100 = 90% -> Near limit (>= 85%)
    expect(find.text('Fuel & Rides'), findsOneWidget);
    expect(find.text('90%'), findsOneWidget);
    expect(find.text('Near limit (≥ 85%)'), findsOneWidget);

    // Switch to Expenses tab
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();
    expect(find.text('Fuel Refill Andes'), findsOneWidget);
    expect(find.text('PERCENTAGE'), findsOneWidget);

    // Switch to Balances tab
    await tester.tap(find.text('Balances'));
    await tester.pumpAndSettle();
    expect(find.text('Camila Trails owes Manuel Rider'), findsOneWidget);
    expect(find.text('USD 36.00'), findsOneWidget);
    expect(find.text('Settle Up'), findsOneWidget);
  });

  testWidgets('AddExpenseScreen switches across split modes and previews totals',
      (tester) async {
    await tester.pumpWidget(
      wrapWithProviders(const AddExpenseScreen(workspaceId: 'ws-andes')),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '100',
    );
    await tester.pumpAndSettle();
    expect(find.text('USD 50.00'), findsNWidgets(2));

    // Switch to Percent mode
    await tester.tap(find.text('Percent'));
    await tester.pumpAndSettle();
    expect(find.text('%'), findsWidgets);

    // Switch to Shares mode
    await tester.tap(find.text('Shares'));
    await tester.pumpAndSettle();
    expect(find.text('x'), findsWidgets);
  });
}
