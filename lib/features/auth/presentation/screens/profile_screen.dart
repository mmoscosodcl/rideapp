import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/constants/app_constants.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_event.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:rideapp/features/auth/presentation/cubit/locale_cubit.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _showEditDialog(
    BuildContext context,
    UserProfileEntity profile,
  ) async {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: profile.displayName);
    final ageCtrl = TextEditingController(text: profile.age?.toString() ?? '');
    final locationCtrl = TextEditingController(text: profile.location ?? '');
    final phoneCtrl = TextEditingController(text: profile.phone ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.profileEditTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: l10n.authFullNameLabel),
              ),
              TextField(
                controller: ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Age'),
              ),
              TextField(
                controller: locationCtrl,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );

    if (saved == true && context.mounted) {
      context.read<AuthBloc>().add(
            AuthProfileUpdateRequested(
              displayName: nameCtrl.text.trim(),
              age: int.tryParse(ageCtrl.text.trim()),
              location: locationCtrl.text.trim(),
              phone: phoneCtrl.text.trim(),
            ),
          );
    }

    nameCtrl.dispose();
    ageCtrl.dispose();
    locationCtrl.dispose();
    phoneCtrl.dispose();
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
                      Row(
                        children: [
                          Expanded(
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 12,
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      '${profile?.followingCount ?? 0}',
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 12,
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      '${profile?.followersCount ?? 0}',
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
                        ],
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
