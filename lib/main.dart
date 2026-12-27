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

  final authRepository = FirebaseAuthRepository();
  runApp(
    RideApp(
      authRepository: authRepository,
      preferencesBox: preferencesBox,
    ),
  );
}

class RideApp extends StatefulWidget {
  const RideApp({
    super.key,
    required this.authRepository,
    this.preferencesBox,
  });

  final AuthRepository authRepository;
  final Box<dynamic>? preferencesBox;

  @override
  State<RideApp> createState() => _RideAppState();
}

class _RideAppState extends State<RideApp> {
  late final AuthBloc _authBloc;
  late final LocaleCubit _localeCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authBloc = AuthBloc(authRepository: widget.authRepository)
      ..add(const AuthSubscriptionRequested());
    _localeCubit = LocaleCubit(preferencesBox: widget.preferencesBox);
    _router = createAppRouter(_authBloc);
  }

  @override
  void dispose() {
    _router.dispose();
    _authBloc.close();
    _localeCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = View.of(context).platformDispatcher.platformBrightness;
    final theme = MaterialTheme(Theme.of(context).textTheme);

    return RepositoryProvider<AuthRepository>.value(
      value: widget.authRepository,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: _authBloc),
          BlocProvider<LocaleCubit>.value(value: _localeCubit),
        ],
        child: BlocListener<AuthBloc, AuthState>(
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
