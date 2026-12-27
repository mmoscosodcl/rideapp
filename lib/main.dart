import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:rideapp/core/constants/app_constants.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/core/router/app_router.dart';
import 'package:rideapp/core/theme/material_theme.dart';
import 'package:rideapp/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_event.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:rideapp/features/auth/presentation/cubit/locale_cubit.dart';
import 'package:rideapp/features/workspaces/data/repositories/firebase_social_repository.dart';
import 'package:rideapp/features/workspaces/data/repositories/firebase_workspaces_repository.dart';
import 'package:rideapp/features/workspaces/domain/repositories/social_repository.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_event.dart';
import 'package:rideapp/features/workspaces/presentation/cubit/social_cubit.dart';
import 'package:rideapp/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Enable Cloud Firestore native offline persistence (Blueprint Section 1).
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  await Hive.initFlutter();
  final preferencesBox = await Hive.openBox<dynamic>(
    AppConstants.preferencesBoxName,
  );

  runApp(
    RideApp(
      authRepository: FirebaseAuthRepository(),
      workspacesRepository: FirebaseWorkspacesRepository(),
      socialRepository: FirebaseSocialRepository(),
      preferencesBox: preferencesBox,
    ),
  );
}

class RideApp extends StatefulWidget {
  const RideApp({
    super.key,
    required this.authRepository,
    required this.workspacesRepository,
    required this.socialRepository,
    this.preferencesBox,
  });

  final AuthRepository authRepository;
  final WorkspacesRepository workspacesRepository;
  final SocialRepository socialRepository;
  final Box<dynamic>? preferencesBox;

  @override
  State<RideApp> createState() => _RideAppState();
}

class _RideAppState extends State<RideApp> {
  late final AuthBloc _authBloc;
  late final WorkspacesBloc _workspacesBloc;
  late final SocialCubit _socialCubit;
  late final LocaleCubit _localeCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authBloc = AuthBloc(authRepository: widget.authRepository)
      ..add(const AuthSubscriptionRequested());
    _workspacesBloc = WorkspacesBloc(
      workspacesRepository: widget.workspacesRepository,
    );
    _socialCubit = SocialCubit(socialRepository: widget.socialRepository);
    _localeCubit = LocaleCubit(preferencesBox: widget.preferencesBox);
    _router = createAppRouter(_authBloc);
  }

  @override
  void dispose() {
    _router.dispose();
    _authBloc.close();
    _workspacesBloc.close();
    _socialCubit.close();
    _localeCubit.close();
    super.dispose();
  }

  void _handleAuthTransition(AuthState state) {
    final session = state.session;
    if (state.isAuthenticated && session != null) {
      final displayName = state.profile?.displayName ??
          session.displayName ??
          (session.email?.split('@').first ?? 'Rider');
      final currency = state.profile?.preferences.baseCurrency ??
          AppConstants.defaultCurrency;

      if (_workspacesBloc.state.currentUid != session.uid) {
        _workspacesBloc.add(
          WorkspacesStarted(
            uid: session.uid,
            displayName: displayName,
            baseCurrency: currency,
          ),
        );
      }
      if (_socialCubit.state.currentUid != session.uid) {
        _socialCubit.start(
          uid: session.uid,
          displayName: displayName,
          photoUrl: session.photoUrl,
        );
      }
    } else if (state.status == AuthStatus.unauthenticated) {
      _workspacesBloc.add(const WorkspacesCleared());
      _socialCubit.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = View.of(context).platformDispatcher.platformBrightness;
    final theme = MaterialTheme(Theme.of(context).textTheme);

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: widget.authRepository),
        RepositoryProvider<WorkspacesRepository>.value(
          value: widget.workspacesRepository,
        ),
        RepositoryProvider<SocialRepository>.value(
          value: widget.socialRepository,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: _authBloc),
          BlocProvider<WorkspacesBloc>.value(value: _workspacesBloc),
          BlocProvider<SocialCubit>.value(value: _socialCubit),
          BlocProvider<LocaleCubit>.value(value: _localeCubit),
        ],
        child: MultiBlocListener(
          listeners: [
            BlocListener<AuthBloc, AuthState>(
              listenWhen: (prev, curr) =>
                  prev.status != curr.status ||
                  prev.session?.uid != curr.session?.uid,
              listener: (context, state) => _handleAuthTransition(state),
            ),
            BlocListener<AuthBloc, AuthState>(
              listenWhen: (prev, curr) =>
                  prev.profile?.preferences.locale !=
                      curr.profile?.preferences.locale &&
                  curr.profile != null,
              listener: (context, state) {
                final savedLocale = state.profile?.preferences.locale;
                if (savedLocale != null) {
                  _localeCubit.setLocaleCode(savedLocale);
                }
              },
            ),
          ],
          child: BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              return MaterialApp.router(
                title: AppConstants.appName,
                debugShowCheckedModeBanner: false,
                locale: locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: brightness == Brightness.light
                    ? theme.light()
                    : theme.dark(),
                routerConfig: _router,
              );
            },
          ),
        ),
      ),
    );
  }
}
