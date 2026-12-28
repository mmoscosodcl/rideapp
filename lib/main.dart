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
import 'package:rideapp/core/services/pending_job.dart';
import 'package:rideapp/core/services/sync_queue_bloc.dart';
import 'package:rideapp/core/services/sync_queue_service.dart';
import 'package:rideapp/core/theme/material_theme.dart';
import 'package:rideapp/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_event.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:rideapp/features/auth/presentation/cubit/locale_cubit.dart';
import 'package:rideapp/features/attention_center/data/repositories/firebase_attention_center_repository.dart';
import 'package:rideapp/features/attention_center/domain/repositories/attention_center_repository.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_bloc.dart';
import 'package:rideapp/features/attention_center/presentation/bloc/notifications_event.dart';
import 'package:rideapp/features/budgets/data/repositories/firebase_budgets_repository.dart';
import 'package:rideapp/features/budgets/domain/repositories/budgets_repository.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_bloc.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_event.dart';
import 'package:rideapp/features/media_gps/data/repositories/device_camera_repository.dart';
import 'package:rideapp/features/media_gps/data/repositories/device_location_repository.dart';
import 'package:rideapp/features/media_gps/data/repositories/local_media_storage_repository.dart';
import 'package:rideapp/features/media_gps/domain/repositories/camera_repository.dart';
import 'package:rideapp/features/media_gps/domain/repositories/location_repository.dart';
import 'package:rideapp/features/media_gps/domain/repositories/media_storage_repository.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_bloc.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_event.dart';
import 'package:rideapp/features/notes/data/repositories/firebase_notes_repository.dart';
import 'package:rideapp/features/notes/data/services/device_voice_input_service.dart';
import 'package:rideapp/features/notes/domain/repositories/notes_repository.dart';
import 'package:rideapp/features/notes/domain/repositories/voice_input_service.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_bloc.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_event.dart';
import 'package:rideapp/features/scores/data/repositories/firebase_scores_repository.dart';
import 'package:rideapp/features/scores/domain/repositories/scores_repository.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_bloc.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_event.dart';
import 'package:rideapp/features/workspaces/data/repositories/firebase_social_repository.dart';
import 'package:rideapp/features/workspaces/data/repositories/firebase_workspaces_repository.dart';
import 'package:rideapp/features/workspaces/domain/repositories/social_repository.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_event.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_state.dart';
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
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(PendingJobAdapter());
  }
  final preferencesBox = await Hive.openBox<dynamic>(
    AppConstants.preferencesBoxName,
  );
  final syncQueueBox = await Hive.openBox<PendingJob>(
    SyncQueueService.boxName,
  );

  runApp(
    RideApp(
      authRepository: FirebaseAuthRepository(),
      workspacesRepository: FirebaseWorkspacesRepository(),
      socialRepository: FirebaseSocialRepository(),
      notesRepository: FirebaseNotesRepository(),
      budgetsRepository: FirebaseBudgetsRepository(),
      scoresRepository: FirebaseScoresRepository(),
      attentionCenterRepository: FirebaseAttentionCenterRepository(),
      voiceInputService: DeviceVoiceInputService(),
      syncQueueService: SyncQueueService(box: syncQueueBox),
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
    required this.notesRepository,
    required this.budgetsRepository,
    required this.voiceInputService,
    ScoresRepository? scoresRepository,
    AttentionCenterRepository? attentionCenterRepository,
    CameraRepository? cameraRepository,
    LocationRepository? locationRepository,
    MediaStorageRepository? mediaStorageRepository,
    SyncQueueService? syncQueueService,
    this.preferencesBox,
  })  : _scoresRepository = scoresRepository,
        _attentionCenterRepository = attentionCenterRepository,
        _cameraRepository = cameraRepository,
        _locationRepository = locationRepository,
        _mediaStorageRepository = mediaStorageRepository,
        _syncQueueService = syncQueueService;

  final AuthRepository authRepository;
  final WorkspacesRepository workspacesRepository;
  final SocialRepository socialRepository;
  final NotesRepository notesRepository;
  final BudgetsRepository budgetsRepository;
  final VoiceInputService voiceInputService;
  final ScoresRepository? _scoresRepository;
  final AttentionCenterRepository? _attentionCenterRepository;
  final CameraRepository? _cameraRepository;
  final LocationRepository? _locationRepository;
  final MediaStorageRepository? _mediaStorageRepository;
  final SyncQueueService? _syncQueueService;
  final Box<dynamic>? preferencesBox;

  @override
  State<RideApp> createState() => _RideAppState();
}

class _RideAppState extends State<RideApp> {
  late final AuthBloc _authBloc;
  late final WorkspacesBloc _workspacesBloc;
  late final SocialCubit _socialCubit;
  late final NotesBloc _notesBloc;
  late final BudgetsBloc _budgetsBloc;
  late final ScoresRepository _scoresRepository;
  late final ScoresBloc _scoresBloc;
  late final AttentionCenterRepository _attentionCenterRepository;
  late final NotificationsBloc _notificationsBloc;
  late final CameraRepository _cameraRepository;
  late final LocationRepository _locationRepository;
  late final MediaStorageRepository _mediaStorageRepository;
  late final MediaGpsBloc _mediaGpsBloc;
  late final SyncQueueBloc _syncQueueBloc;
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
    _notesBloc = NotesBloc(notesRepository: widget.notesRepository);
    _budgetsBloc = BudgetsBloc(budgetsRepository: widget.budgetsRepository);
    _scoresRepository = widget._scoresRepository ?? FirebaseScoresRepository();
    _scoresBloc = ScoresBloc(scoresRepository: _scoresRepository);
    _attentionCenterRepository = widget._attentionCenterRepository ??
        FirebaseAttentionCenterRepository();
    _notificationsBloc = NotificationsBloc(
      repository: _attentionCenterRepository,
    );
    _cameraRepository = widget._cameraRepository ?? DeviceCameraRepository();
    _locationRepository =
        widget._locationRepository ?? const DeviceLocationRepository();
    _mediaStorageRepository =
        widget._mediaStorageRepository ?? LocalMediaStorageRepository();
    _mediaGpsBloc = MediaGpsBloc(
      cameraRepository: _cameraRepository,
      locationRepository: _locationRepository,
      storageRepository: _mediaStorageRepository,
    );
    _syncQueueBloc = SyncQueueBloc(
      queueService: widget._syncQueueService ?? SyncQueueService(),
    )..add(const SyncQueueStarted());
    _localeCubit = LocaleCubit(preferencesBox: widget.preferencesBox);
    _router = createAppRouter(_authBloc);
  }

  @override
  void dispose() {
    _router.dispose();
    _authBloc.close();
    _workspacesBloc.close();
    _socialCubit.close();
    _notesBloc.close();
    _budgetsBloc.close();
    _scoresBloc.close();
    _notificationsBloc.close();
    _mediaGpsBloc.close();
    _syncQueueBloc.close();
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
      if (_notificationsBloc.state.currentUid != session.uid) {
        _notificationsBloc.add(NotificationsStarted(session.uid));
      }
    } else if (state.status == AuthStatus.unauthenticated) {
      _workspacesBloc.add(const WorkspacesCleared());
      _notesBloc.add(const NotesCleared());
      _budgetsBloc.add(const BudgetsCleared());
      _scoresBloc.add(const ScoresCleared());
      _notificationsBloc.add(const NotificationsCleared());
      _mediaGpsBloc.add(const MediaGpsDraftCleared());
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
        RepositoryProvider<NotesRepository>.value(
          value: widget.notesRepository,
        ),
        RepositoryProvider<BudgetsRepository>.value(
          value: widget.budgetsRepository,
        ),
        RepositoryProvider<ScoresRepository>.value(value: _scoresRepository),
        RepositoryProvider<AttentionCenterRepository>.value(
          value: _attentionCenterRepository,
        ),
        RepositoryProvider<CameraRepository>.value(value: _cameraRepository),
        RepositoryProvider<LocationRepository>.value(value: _locationRepository),
        RepositoryProvider<MediaStorageRepository>.value(
          value: _mediaStorageRepository,
        ),
        RepositoryProvider<VoiceInputService>.value(
          value: widget.voiceInputService,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: _authBloc),
          BlocProvider<WorkspacesBloc>.value(value: _workspacesBloc),
          BlocProvider<SocialCubit>.value(value: _socialCubit),
          BlocProvider<NotesBloc>.value(value: _notesBloc),
          BlocProvider<BudgetsBloc>.value(value: _budgetsBloc),
          BlocProvider<ScoresBloc>.value(value: _scoresBloc),
          BlocProvider<NotificationsBloc>.value(value: _notificationsBloc),
          BlocProvider<MediaGpsBloc>.value(value: _mediaGpsBloc),
          BlocProvider<SyncQueueBloc>.value(value: _syncQueueBloc),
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
            BlocListener<WorkspacesBloc, WorkspacesState>(
              listenWhen: (prev, curr) =>
                  prev.activeWorkspace?.id != curr.activeWorkspace?.id,
              listener: (context, state) {
                final wsId = state.activeWorkspace?.id;
                if (wsId != null) {
                  _notesBloc.add(NotesWorkspaceSubscribed(wsId));
                  _budgetsBloc.add(BudgetsWorkspaceSubscribed(wsId));
                  _scoresBloc.add(ScoresWorkspaceSubscribed(wsId));
                } else {
                  _notesBloc.add(const NotesCleared());
                  _budgetsBloc.add(const BudgetsCleared());
                  _scoresBloc.add(const ScoresCleared());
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
