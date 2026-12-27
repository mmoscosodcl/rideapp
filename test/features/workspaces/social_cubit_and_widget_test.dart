import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/workspaces/domain/entities/public_profile_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';
import 'package:rideapp/features/workspaces/domain/repositories/social_repository.dart';
import 'package:rideapp/features/workspaces/presentation/cubit/social_cubit.dart';
import 'package:rideapp/features/workspaces/presentation/screens/community_social_screen.dart';
import 'package:rideapp/features/workspaces/presentation/widgets/invite_qr_sheet.dart';

class MockSocialRepository extends Mock implements SocialRepository {}

void main() {
  late MockSocialRepository socialRepo;
  late StreamController<List<PublicProfileEntity>> profilesController;
  late StreamController<Set<String>> followingController;
  late StreamController<Set<String>> followersController;

  const riders = <PublicProfileEntity>[
    PublicProfileEntity(uid: 'uid-me', displayName: 'Manuel Rider'),
    PublicProfileEntity(
      uid: 'uid-peer',
      displayName: 'Camila Trails',
      bio: 'Mountain gravel rider',
    ),
  ];

  setUp(() {
    socialRepo = MockSocialRepository();
    profilesController = StreamController<List<PublicProfileEntity>>.broadcast();
    followingController = StreamController<Set<String>>.broadcast();
    followersController = StreamController<Set<String>>.broadcast();

    when(
      () => socialRepo.syncPublicProfile(
        uid: any(named: 'uid'),
        displayName: any(named: 'displayName'),
        photoUrl: any(named: 'photoUrl'),
      ),
    ).thenAnswer((_) async {});
    when(() => socialRepo.watchPublicProfiles())
        .thenAnswer((_) => profilesController.stream);
    when(() => socialRepo.watchFollowingIds('uid-me'))
        .thenAnswer((_) => followingController.stream);
    when(() => socialRepo.watchFollowerIds('uid-me'))
        .thenAnswer((_) => followersController.stream);
    when(
      () => socialRepo.followUser(
        currentUid: 'uid-me',
        targetUid: 'uid-peer',
      ),
    ).thenAnswer((_) async {});
  });

  tearDown(() async {
    await profilesController.close();
    await followingController.close();
    await followersController.close();
  });

  Widget wrapLocalized(Widget child) {
    return MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    );
  }

  testWidgets('CommunitySocialScreen lists peers and triggers followUser',
      (tester) async {
    final cubit = SocialCubit(socialRepository: socialRepo);
    await cubit.start(uid: 'uid-me', displayName: 'Manuel Rider');

    await tester.pumpWidget(
      wrapLocalized(
        BlocProvider<SocialCubit>(
          create: (_) => cubit,
          child: const CommunitySocialScreen(),
        ),
      ),
    );

    profilesController.add(riders);
    followingController.add(const <String>{});
    followersController.add(const <String>{'uid-peer'});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Camila Trails'), findsOneWidget);
    expect(find.text('Manuel Rider'), findsNothing); // excludes self
    expect(find.text('Follow'), findsOneWidget);

    await tester.tap(find.byKey(const Key('social_follow_btn_uid-peer')));
    await tester.pump();

    verify(
      () => socialRepo.followUser(
        currentUid: 'uid-me',
        targetUid: 'uid-peer',
      ),
    ).called(1);
  });

  testWidgets('InviteQrSheet renders QR code and token', (tester) async {
    final invite = WorkspaceInviteEntity(
      id: 'inv-10',
      workspaceId: 'ws-10',
      token: 'RIDEAPP987654',
      role: WorkspaceRole.editor,
      expiresAt: DateTime(2027, 1, 10),
      createdBy: 'uid-me',
    );

    await tester.pumpWidget(
      wrapLocalized(
        Scaffold(
          body: InviteQrSheet(
            workspaceName: 'Andes Roadtrip',
            invite: invite,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('invite_qr_image')), findsOneWidget);
    expect(find.text('RIDEAPP987654'), findsOneWidget);
    expect(find.text('Andes Roadtrip • EDITOR'), findsOneWidget);
  });
}
