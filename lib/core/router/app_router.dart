import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/presentation/app_shell.dart';
import 'package:rideapp/features/attention_center/presentation/screens/attention_center_screen.dart';
import 'package:rideapp/features/attention_center/presentation/screens/audit_trail_screen.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:rideapp/features/auth/presentation/screens/auth_screen.dart';
import 'package:rideapp/features/auth/presentation/screens/profile_screen.dart';
import 'package:rideapp/features/budgets/presentation/screens/add_expense_screen.dart';
import 'package:rideapp/features/budgets/presentation/screens/budgets_ledger_screen.dart';
import 'package:rideapp/features/media_gps/presentation/widgets/media_capture_preview_sheet.dart';
import 'package:rideapp/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:rideapp/features/notes/presentation/screens/notes_list_screen.dart';
import 'package:rideapp/features/scores/presentation/screens/create_score_screen.dart';
import 'package:rideapp/features/scores/presentation/screens/public_score_share_screen.dart';
import 'package:rideapp/features/scores/presentation/screens/scores_list_screen.dart';
import 'package:rideapp/features/workspaces/presentation/screens/accept_invite_screen.dart';
import 'package:rideapp/features/workspaces/presentation/screens/community_social_screen.dart';
import 'package:rideapp/features/workspaces/presentation/screens/workspace_detail_screen.dart';
import 'package:rideapp/features/workspaces/presentation/screens/workspace_selector_screen.dart';

/// Bridges a [Stream] (such as [AuthBloc.stream]) into a [ChangeNotifier]
/// for [GoRouter.refreshListenable].
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Builds the application's declarative [GoRouter] with auth redirect guards.
GoRouter createAppRouter(AuthBloc authBloc) {
  final refreshListenable = GoRouterRefreshStream(authBloc.stream);

  return GoRouter(
    initialLocation: '/workspaces',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = authBloc.state;
      final location = state.matchedLocation;
      final isAuthRoute = location == '/auth';
      final isSplashRoute = location == '/splash';
      final isPublicShareRoute = location.startsWith('/s/');

      if (isPublicShareRoute) {
        return null;
      }

      if (authState.status == AuthStatus.unknown) {
        return isSplashRoute ? null : '/splash';
      }

      if (!authState.isAuthenticated) {
        return isAuthRoute ? null : '/auth';
      }

      if (isAuthRoute || isSplashRoute) {
        return '/workspaces';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/community',
        builder: (context, state) => const CommunitySocialScreen(),
      ),
      GoRoute(
        path: '/media-gps',
        builder: (context, state) => const MediaCapturePreviewSheet(),
      ),
      GoRoute(
        path: '/s/:scoreId',
        builder: (context, state) => PublicScoreShareScreen(
          scoreId: state.pathParameters['scoreId']!,
        ),
      ),
      GoRoute(
        path: '/attention-center',
        builder: (context, state) => const AttentionCenterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/workspaces',
                builder: (context, state) => const WorkspaceSelectorScreen(),
                routes: [
                  GoRoute(
                    path: ':wsId',
                    builder: (context, state) => WorkspaceDetailScreen(
                      workspaceId: state.pathParameters['wsId']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'join',
                        builder: (context, state) => AcceptInviteScreen(
                          workspaceId: state.pathParameters['wsId']!,
                          inviteId:
                              state.uri.queryParameters['inviteId'] ?? '',
                          token: state.uri.queryParameters['token'] ?? '',
                        ),
                      ),
                      GoRoute(
                        path: 'notes/:noteId',
                        builder: (context, state) => NoteEditorScreen(
                          workspaceId: state.pathParameters['wsId']!,
                          noteId: state.pathParameters['noteId'],
                        ),
                      ),
                      GoRoute(
                        path: 'expenses/new',
                        builder: (context, state) => AddExpenseScreen(
                          workspaceId: state.pathParameters['wsId']!,
                        ),
                      ),
                      GoRoute(
                        path: 'scores/new',
                        builder: (context, state) => CreateScoreScreen(
                          workspaceId: state.pathParameters['wsId']!,
                        ),
                      ),
                      GoRoute(
                        path: 'audit',
                        builder: (context, state) => AuditTrailScreen(
                          workspaceId: state.pathParameters['wsId']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notes',
                builder: (context, state) => const NotesListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/budgets',
                builder: (context, state) => const BudgetsLedgerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/scores',
                builder: (context, state) => const ScoresListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
