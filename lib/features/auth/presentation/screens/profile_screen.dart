import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/constants/app_constants.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_event.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:rideapp/features/auth/presentation/cubit/locale_cubit.dart';
import 'package:rideapp/features/workspaces/presentation/cubit/social_cubit.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _showEditDialog(
    BuildContext context,
    UserProfileEntity profile,
  ) async {
    final result = await showDialog<_EditProfileResult>(
      context: context,
      builder: (_) => _EditProfileDialog(profile: profile),
    );

    if (result != null && context.mounted) {
      context.read<AuthBloc>().add(
            AuthProfileUpdateRequested(
              displayName: result.displayName,
              age: result.age,
              location: result.location,
              phone: result.phone,
            ),
          );
    }
  }

  void _updatePreferences(
    BuildContext context,
    UserProfileEntity? profile,
    UserPreferences nextPreferences,
  ) {
    context.read<LocaleCubit>().setLocaleCode(nextPreferences.locale);
    if (profile != null) {
      context
          .read<AuthBloc>()
          .add(AuthPreferencesUpdateRequested(nextPreferences));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final currentLocale = context.watch<LocaleCubit>().state.languageCode;

    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (prev, curr) =>
          prev.infoMessage != curr.infoMessage ||
          prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: theme.colorScheme.error,
            ),
          );
          context.read<AuthBloc>().add(const AuthFeedbackCleared());
        } else if (state.infoMessage != null) {
          final text = state.infoMessage == 'preferences_saved'
              ? l10n.profilePreferencesSaved
              : l10n.profileUpdatedMessage;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(text)),
          );
          context.read<AuthBloc>().add(const AuthFeedbackCleared());
        }
      },
      builder: (context, state) {
        final session = state.session;
        final profile = state.profile;
        final prefs = profile?.preferences ??
            UserPreferences(locale: currentLocale);

        final displayName = profile?.displayName ??
            session?.displayName ??
            (session?.isAnonymous == true ? 'Guest Rider' : 'Rider');
        final email = profile?.email ??
            session?.email ??
            l10n.profileAuthSessionOnly;
        final initial =
            displayName.isNotEmpty ? displayName[0].toUpperCase() : 'R';

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: theme.colorScheme.inversePrimary,
              title: Text(l10n.profileTitle),
              actions: [
                IconButton(
                  key: const Key('profile_sign_out_icon'),
                  icon: const Icon(Icons.logout),
                  tooltip: l10n.authSignOut,
                  onPressed: state.isSubmitting
                      ? null
                      : () => context
                          .read<AuthBloc>()
                          .add(const AuthSignOutRequested()),
                ),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(
                    key: const Key('profile_tab_info'),
                    icon: const Icon(Icons.person),
                    text: l10n.profileTitle,
                  ),
                  Tab(
                    key: const Key('profile_tab_preferences'),
                    icon: const Icon(Icons.tune),
                    text: l10n.profileSettingsTab,
                  ),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(
                          initial,
                          style: theme.textTheme.headlineLarge?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        displayName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Chip(
                        avatar: Icon(
                          profile != null
                              ? Icons.cloud_done
                              : Icons.person_outline,
                          size: 18,
                        ),
                        label: Text(
                          profile != null
                              ? l10n.profileSyncedFirestore
                              : l10n.profileAuthSessionOnly,
                        ),
                      ),
                      const SizedBox(height: 16),
                      BlocBuilder<SocialCubit, SocialState>(
                        builder: (context, socialState) {
                          final followingCount = socialState.currentUid != null
                              ? socialState.followingIds.length
                              : (profile?.followingCount ?? 0);
                          final followersCount = socialState.currentUid != null
                              ? socialState.followerIds.length
                              : (profile?.followersCount ?? 0);

                          return Row(
                            children: [
                              Expanded(
                                child: Card(
                                  child: InkWell(
                                    key: const Key('profile_following_card'),
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => context.push('/community'),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                        horizontal: 12,
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            '$followingCount',
                                            style: theme.textTheme.titleLarge
                                                ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            l10n.profileFollowing,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Card(
                                  child: InkWell(
                                    key: const Key('profile_followers_card'),
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => context.push('/community'),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                        horizontal: 12,
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            '$followersCount',
                                            style: theme.textTheme.titleLarge
                                                ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            l10n.profileFollowers,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.language),
                              title: Text(l10n.profileLanguageLabel),
                              trailing: Text(
                                currentLocale == 'es'
                                    ? l10n.profileLanguageSpanish
                                    : l10n.profileLanguageEnglish,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: const Icon(Icons.currency_exchange),
                              title: Text(l10n.profileBaseCurrencyLabel),
                              trailing: Text(
                                prefs.baseCurrency,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: const Icon(Icons.location_on_outlined),
                              title: Text(l10n.profileGpsPrivacyLabel),
                              trailing: Text(
                                _privacyLabel(l10n, prefs.gpsPrivacyDefault),
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (profile != null) ...[
                            FilledButton.icon(
                              onPressed: () =>
                                  _showEditDialog(context, profile),
                              icon: const Icon(Icons.edit),
                              label: Text(l10n.commonEdit),
                            ),
                            const SizedBox(width: 12),
                          ],
                          OutlinedButton.icon(
                            key: const Key('profile_sign_out_button'),
                            onPressed: () => context
                                .read<AuthBloc>()
                                .add(const AuthSignOutRequested()),
                            icon: const Icon(Icons.logout),
                            label: Text(l10n.authSignOut),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      l10n.profileLanguageLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      key: const Key('prefs_locale_segmented'),
                      segments: [
                        ButtonSegment<String>(
                          value: 'en',
                          label: Text(l10n.profileLanguageEnglish),
                          icon: const Icon(Icons.translate),
                        ),
                        ButtonSegment<String>(
                          value: 'es',
                          label: Text(l10n.profileLanguageSpanish),
                          icon: const Icon(Icons.translate),
                        ),
                      ],
                      selected: <String>{currentLocale},
                      onSelectionChanged: (selection) {
                        _updatePreferences(
                          context,
                          profile,
                          prefs.copyWith(locale: selection.first),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Text(
                      l10n.profileBaseCurrencyLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: const Key('prefs_currency_dropdown'),
                      initialValue: AppConstants.supportedCurrencies
                              .contains(prefs.baseCurrency)
                          ? prefs.baseCurrency
                          : AppConstants.defaultCurrency,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                      items: AppConstants.supportedCurrencies
                          .map(
                            (code) => DropdownMenuItem<String>(
                              value: code,
                              child: Text(code),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        _updatePreferences(
                          context,
                          profile,
                          prefs.copyWith(baseCurrency: value),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Text(
                      l10n.profileGpsPrivacyLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<GpsPrivacy>(
                      key: const Key('prefs_gps_privacy_segmented'),
                      segments: [
                        ButtonSegment<GpsPrivacy>(
                          value: GpsPrivacy.exact,
                          label: Text(l10n.privacyExact),
                        ),
                        ButtonSegment<GpsPrivacy>(
                          value: GpsPrivacy.cityOnly,
                          label: Text(l10n.privacyCityOnly),
                        ),
                        ButtonSegment<GpsPrivacy>(
                          value: GpsPrivacy.stripped,
                          label: Text(l10n.privacyStripped),
                        ),
                      ],
                      selected: <GpsPrivacy>{prefs.gpsPrivacyDefault},
                      onSelectionChanged: (selection) {
                        _updatePreferences(
                          context,
                          profile,
                          prefs.copyWith(gpsPrivacyDefault: selection.first),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _privacyLabel(AppLocalizations l10n, GpsPrivacy privacy) {
    return switch (privacy) {
      GpsPrivacy.exact => l10n.privacyExact,
      GpsPrivacy.cityOnly => l10n.privacyCityOnly,
      GpsPrivacy.stripped => l10n.privacyStripped,
    };
  }
}

class _EditProfileResult {
  const _EditProfileResult({
    required this.displayName,
    this.age,
    this.location,
    this.phone,
  });

  final String displayName;
  final int? age;
  final String? location;
  final String? phone;
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.profile});

  final UserProfileEntity profile;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _phoneCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.displayName);
    _ageCtrl = TextEditingController(text: widget.profile.age?.toString() ?? '');
    _locationCtrl = TextEditingController(text: widget.profile.location ?? '');
    _phoneCtrl = TextEditingController(text: widget.profile.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _locationCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.profileEditTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(labelText: l10n.authFullNameLabel),
            ),
            TextField(
              controller: _ageCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Age'),
            ),
            TextField(
              controller: _locationCtrl,
              decoration: const InputDecoration(labelText: 'Location'),
            ),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _EditProfileResult(
              displayName: _nameCtrl.text.trim(),
              age: int.tryParse(_ageCtrl.text.trim()),
              location: _locationCtrl.text.trim(),
              phone: _phoneCtrl.text.trim(),
            ),
          ),
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
