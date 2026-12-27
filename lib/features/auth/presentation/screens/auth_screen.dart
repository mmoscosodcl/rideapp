import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_event.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:rideapp/features/auth/presentation/cubit/locale_cubit.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submitEmailPassword(BuildContext context) {
    if (!_formKey.currentState!.validate()) return;
    final localeCode = context.read<LocaleCubit>().state.languageCode;
    final authBloc = context.read<AuthBloc>();

    if (_isSignUp) {
      authBloc.add(
        AuthRegisterWithEmailRequested(
          displayName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          initialPreferences: UserPreferences(locale: localeCode),
        ),
      );
    } else {
      authBloc.add(
        AuthSignInWithEmailRequested(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final activeLocale = context.watch<LocaleCubit>().state.languageCode;

    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (prev, curr) => prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        final error = state.errorMessage;
        if (error != null && error.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error),
              backgroundColor: theme.colorScheme.error,
            ),
          );
          context.read<AuthBloc>().add(const AuthFeedbackCleared());
        }
      },
      builder: (context, state) {
        final isLoading = state.isSubmitting;

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, right: 16),
                    child: SegmentedButton<String>(
                      key: const Key('auth_locale_toggle'),
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment<String>(value: 'en', label: Text('EN')),
                        ButtonSegment<String>(value: 'es', label: Text('ES')),
                      ],
                      selected: <String>{activeLocale},
                      onSelectionChanged: (selection) {
                        context
                            .read<LocaleCubit>()
                            .setLocaleCode(selection.first);
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 16.0,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SvgPicture.asset(
                              'assets/icons/8723177_route_map_icon.svg',
                              semanticsLabel: 'rideapp logo',
                              width: 72,
                              height: 72,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.appTitle,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isSignUp
                                  ? l10n.authCreateAccountSubtitle
                                  : l10n.authSignInSubtitle,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 24),
                            SegmentedButton<bool>(
                              key: const Key('auth_mode_toggle'),
                              segments: [
                                ButtonSegment<bool>(
                                  value: false,
                                  label: Text(l10n.authSignIn),
                                  icon: const Icon(Icons.login),
                                ),
                                ButtonSegment<bool>(
                                  value: true,
                                  label: Text(l10n.authCreateAccount),
                                  icon: const Icon(Icons.person_add),
                                ),
                              ],
                              selected: <bool>{_isSignUp},
                              onSelectionChanged: isLoading
                                  ? null
                                  : (selection) {
                                      setState(
                                        () => _isSignUp = selection.first,
                                      );
                                    },
                            ),
                            const SizedBox(height: 20),
                            Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_isSignUp) ...[
                                    TextFormField(
                                      key: const Key('auth_name_field'),
                                      controller: _nameController,
                                      textInputAction: TextInputAction.next,
                                      decoration: InputDecoration(
                                        labelText: l10n.authFullNameLabel,
                                        prefixIcon:
                                            const Icon(Icons.person_outline),
                                        border: const OutlineInputBorder(),
                                      ),
                                      validator: (value) {
                                        if (!_isSignUp) return null;
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return l10n.authFullNameError;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                  TextFormField(
                                    key: const Key('auth_email_field'),
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    autofillHints: const [AutofillHints.email],
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      labelText: l10n.authEmailLabel,
                                      prefixIcon:
                                          const Icon(Icons.email_outlined),
                                      border: const OutlineInputBorder(),
                                    ),
                                    validator: (value) {
                                      final trimmed = value?.trim() ?? '';
                                      if (trimmed.isEmpty ||
                                          !trimmed.contains('@')) {
                                        return l10n.authEmailError;
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    key: const Key('auth_password_field'),
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) =>
                                        _submitEmailPassword(context),
                                    decoration: InputDecoration(
                                      labelText: l10n.authPasswordLabel,
                                      prefixIcon:
                                          const Icon(Icons.lock_outline),
                                      border: const OutlineInputBorder(),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off
                                              : Icons.visibility,
                                        ),
                                        onPressed: () {
                                          setState(
                                            () => _obscurePassword =
                                                !_obscurePassword,
                                          );
                                        },
                                      ),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.length < 6) {
                                        return l10n.authPasswordError;
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),
                                  FilledButton(
                                    key: const Key('auth_submit_button'),
                                    onPressed: isLoading
                                        ? null
                                        : () => _submitEmailPassword(context),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                    ),
                                    child: isLoading
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(
                                            _isSignUp
                                                ? l10n.authCreateAccount
                                                : l10n.authSignIn,
                                          ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    l10n.authOr,
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              key: const Key('auth_google_button'),
                              onPressed: isLoading
                                  ? null
                                  : () => context.read<AuthBloc>().add(
                                        const AuthSignInWithGoogleRequested(),
                                      ),
                              icon: const Icon(Icons.g_mobiledata, size: 28),
                              label: Text(l10n.authContinueWithGoogle),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton.icon(
                              key: const Key('auth_guest_button'),
                              onPressed: isLoading
                                  ? null
                                  : () => context.read<AuthBloc>().add(
                                        const AuthSignInAnonymouslyRequested(),
                                      ),
                              icon: const Icon(Icons.person_outline),
                              label: Text(l10n.authContinueAsGuest),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
