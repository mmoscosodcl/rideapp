// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'rideapp';

  @override
  String get commonSave => 'Save';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get workspaceTitle => 'Workspaces';

  @override
  String get workspacePlaceholderSubtitle =>
      'Multi-tenant personal, family, and group workspaces arrive in Sprint 2.';

  @override
  String get notesTitle => 'Notes';

  @override
  String get notesSearchPlaceholder => 'Search notes, tags, or lists...';

  @override
  String get voiceListening => 'Listening... speak now';

  @override
  String get budgetsLedgerTitle => 'Expenses & Balances';

  @override
  String get debtSettlementAction => 'Settle Up';

  @override
  String get scoreCardTitle => 'Score & Review';

  @override
  String get shareCardAction => 'Share Score Card';

  @override
  String get privacyExact => 'Exact Location';

  @override
  String get privacyCityOnly => 'City Only';

  @override
  String get privacyStripped => 'No Location Data';

  @override
  String get attentionCenterTitle => 'Attention Center';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authCreateAccount => 'Create Account';

  @override
  String get authSignInSubtitle => 'Sign in with your account';

  @override
  String get authCreateAccountSubtitle =>
      'Create your account to sync workspaces, notes & budgets';

  @override
  String get authFullNameLabel => 'Full Name';

  @override
  String get authFullNameError => 'Enter your name';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authEmailError => 'Enter a valid email address';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authPasswordError => 'Password must be at least 6 characters';

  @override
  String get authOr => 'OR';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authContinueAsGuest => 'Continue as Guest';

  @override
  String get authSignOut => 'Sign Out';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileSettingsTab => 'Preferences';

  @override
  String get profileSyncedFirestore => 'Synced with Cloud Firestore';

  @override
  String get profileAuthSessionOnly => 'Guest session (not synced)';

  @override
  String get profileFollowing => 'Following';

  @override
  String get profileFollowers => 'Followers';

  @override
  String get profileLanguageLabel => 'Language';

  @override
  String get profileLanguageEnglish => 'English';

  @override
  String get profileLanguageSpanish => 'Español';

  @override
  String get profileBaseCurrencyLabel => 'Base Currency';

  @override
  String get profileGpsPrivacyLabel => 'Default GPS Privacy';

  @override
  String get profilePreferencesSaved => 'Preferences saved to Cloud Firestore.';

  @override
  String get profileEditTitle => 'Edit Profile';

  @override
  String get profileUpdatedMessage => 'Profile updated in Cloud Firestore.';

  @override
  String get navWorkspaces => 'Workspaces';

  @override
  String get navNotes => 'Notes';

  @override
  String get navBudgets => 'Budgets';

  @override
  String get navScores => 'Scores';

  @override
  String get navProfile => 'Profile';

  @override
  String get moduleComingSoon => 'Scheduled for upcoming sprint';
}
