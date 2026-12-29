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
  String get commonCopy => 'Copy';

  @override
  String get commonCopied => 'Copied to clipboard';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonClose => 'Close';

  @override
  String get workspaceTitle => 'Workspaces';

  @override
  String get workspacePlaceholderSubtitle =>
      'Multi-tenant personal, family, and group workspaces.';

  @override
  String get workspaceCreateAction => 'New Workspace';

  @override
  String get workspaceCreateTitle => 'Create Workspace';

  @override
  String get workspaceNameLabel => 'Workspace Name';

  @override
  String get workspaceNameError => 'Enter a workspace name';

  @override
  String get workspaceTypeLabel => 'Workspace Type';

  @override
  String get workspaceTypePersonal => 'Personal';

  @override
  String get workspaceTypeFamily => 'Family';

  @override
  String get workspaceTypeGroup => 'Group';

  @override
  String get workspaceActiveBadge => 'Active';

  @override
  String get workspaceMembersTab => 'Members';

  @override
  String get workspaceInvitesTab => 'Invites';

  @override
  String get workspaceSettingsTab => 'Settings';

  @override
  String get workspaceOnlineNow => 'Online now';

  @override
  String get workspaceInviteMember => 'Invite Member';

  @override
  String get workspaceInviteEmailOptional => 'Email (optional)';

  @override
  String get workspaceInviteRoleLabel => 'Role';

  @override
  String get workspaceInviteGenerate => 'Generate QR Invite';

  @override
  String get workspaceInviteQrTitle => 'Workspace Invite QR';

  @override
  String get workspaceInviteScanHint =>
      'Scan this QR code or share the invite link to join.';

  @override
  String get workspaceInviteLinkLabel => 'Deep Link';

  @override
  String get workspaceInviteTokenLabel => 'Invite Token';

  @override
  String get workspaceInviteAcceptTitle => 'Join Workspace';

  @override
  String get workspaceInviteAcceptButton => 'Accept Invitation';

  @override
  String get workspaceSoftDeleteAction => 'Archive Workspace';

  @override
  String get workspaceSoftDeleteConfirm =>
      'Archive this workspace? Data is soft-deleted and preserved for audit.';

  @override
  String get workspaceRoleOwner => 'Owner';

  @override
  String get workspaceRoleAdmin => 'Admin';

  @override
  String get workspaceRoleEditor => 'Editor';

  @override
  String get workspaceRoleViewer => 'Viewer';

  @override
  String get workspaceEmptyState =>
      'No workspaces yet. Create your first workspace to begin.';

  @override
  String get socialCommunityTitle => 'Rider Community';

  @override
  String get socialFollow => 'Follow';

  @override
  String get socialFollowingButton => 'Following';

  @override
  String get socialNoRidersYet => 'No other riders discovered yet.';

  @override
  String get notesTitle => 'Notes';

  @override
  String get notesSearchPlaceholder => 'Search notes, tags, or lists...';

  @override
  String get notesNewAction => 'New Note';

  @override
  String get notesCreateTitle => 'New Note';

  @override
  String get notesEditTitle => 'Edit Note';

  @override
  String get notesTitleLabel => 'Title';

  @override
  String get notesContentLabel => 'Write markdown note...';

  @override
  String get notesModeText => 'Text Note';

  @override
  String get notesModeChecklist => 'Checklist';

  @override
  String get notesChecklistAddHint => 'Add checklist item...';

  @override
  String get notesPinnedSection => 'Pinned';

  @override
  String get notesOthersSection => 'Others';

  @override
  String get notesArchivedFilter => 'Archived';

  @override
  String get notesActiveFilter => 'Active';

  @override
  String get notesAllTags => 'All';

  @override
  String get notesTagHint => 'Add tag';

  @override
  String get notesColorLabel => 'Color';

  @override
  String get notesReminderLabel => 'Reminder';

  @override
  String get notesReminderNone => 'No reminder set';

  @override
  String get notesReminderClear => 'Clear reminder';

  @override
  String get notesMoveWorkspace => 'Move to Workspace';

  @override
  String get notesMovedSuccess => 'Note moved to target workspace.';

  @override
  String get notesSoftDeleteConfirm =>
      'Soft-delete this note? It will be hidden and preserved for audit.';

  @override
  String get notesEmptyState =>
      'No notes in this workspace yet. Tap New Note to capture one.';

  @override
  String get notesPinTooltip => 'Pin note';

  @override
  String get notesArchiveTooltip => 'Archive note';

  @override
  String get voiceListening => 'Listening... speak now';

  @override
  String get voiceStartTooltip => 'Voice to text';

  @override
  String get voiceStopTooltip => 'Stop listening';

  @override
  String get voicePrivacyHint =>
      'Audio is transcribed on-device and purged immediately.';

  @override
  String get voiceUnavailable =>
      'On-device speech recognition is unavailable on this device.';

  @override
  String get syncStatusOnline => 'Synced';

  @override
  String get syncStatusOffline => 'Offline';

  @override
  String syncPendingCount(int count) {
    return '$count queued';
  }

  @override
  String get budgetsLedgerTitle => 'Expenses & Balances';

  @override
  String get budgetsTabOverview => 'Budgets';

  @override
  String get budgetsTabExpenses => 'Expenses';

  @override
  String get budgetsTabBalances => 'Balances';

  @override
  String get budgetsSetCapAction => 'Set Budget Cap';

  @override
  String get budgetsMonthlyCapLabel => 'Monthly Cap';

  @override
  String get budgetsThresholdLabel => 'Alert Threshold (%)';

  @override
  String get budgetsGlobalLabel => 'All Categories (Global)';

  @override
  String get budgetsCategoryLabel => 'Category';

  @override
  String get budgetsWarningNearLimit => 'Near limit (≥ 85%)';

  @override
  String get budgetsAlertExceeded => 'Budget exceeded!';

  @override
  String get budgetsEmptyState => 'No monthly budgets configured yet.';

  @override
  String get expensesAddAction => 'Log Expense';

  @override
  String get expensesCreateTitle => 'Log Split Expense';

  @override
  String get expensesDescriptionLabel => 'Description';

  @override
  String get expensesDescriptionError => 'Enter an expense description';

  @override
  String get expensesAmountLabel => 'Amount';

  @override
  String get expensesAmountError => 'Enter a positive amount';

  @override
  String get expensesCurrencyLabel => 'Currency';

  @override
  String get expensesExchangeRateLabel => 'Exchange Rate';

  @override
  String get expensesBaseEquivalent => 'Base total';

  @override
  String get expensesPaidByLabel => 'Paid by';

  @override
  String get expensesSplitTypeLabel => 'Split Mode';

  @override
  String get expensesSplitEqual => 'Equal';

  @override
  String get expensesSplitExact => 'Exact';

  @override
  String get expensesSplitPercentage => 'Percent';

  @override
  String get expensesSplitShares => 'Shares';

  @override
  String get expensesEmptyState =>
      'No expenses recorded in this workspace yet.';

  @override
  String get balancesSimplifiedTitle => 'Simplified Debts';

  @override
  String get balancesAllSettled => 'All balances are settled!';

  @override
  String get balancesOwes => 'owes';

  @override
  String get balancesSettlementHistory => 'Settlement History';

  @override
  String get debtSettlementAction => 'Settle Up';

  @override
  String get settlementRecordedMessage =>
      'Settlement recorded in Cloud Firestore.';

  @override
  String get settlementNoteLabel => 'Payment note (optional)';

  @override
  String get settlementAmountLabel => 'Settlement Amount';

  @override
  String get scoreCardTitle => 'Score & Review';

  @override
  String get shareCardAction => 'Share Score Card';

  @override
  String get scoresFeedTitle => 'Scores & Reviews';

  @override
  String get scoresTabWorkspace => 'Workspace';

  @override
  String get scoresTabPublic => 'Public Feed';

  @override
  String get scoresCreateAction => 'New Score';

  @override
  String get scoresCreateTitle => 'Create Score & Review';

  @override
  String get scoresTitleLabel => 'Ride / Spot Title';

  @override
  String get scoresTitleError => 'Enter a title for this score';

  @override
  String get scoresReviewLabel => 'Review notes (optional)';

  @override
  String get scoresOverallLabel => 'Overall Score';

  @override
  String get scoresRubricTitle => 'Weighted Rubric (1.0 - 10.0)';

  @override
  String get scoresWeightLabel => 'Weight';

  @override
  String get scoresVisibilityLabel => 'Visibility Scope';

  @override
  String get scoresVisibilityPrivate => 'Private';

  @override
  String get scoresVisibilityGroup => 'Group';

  @override
  String get scoresVisibilityPublic => 'Public';

  @override
  String get scoresAttachPhotoAction => 'Capture / Attach GPS Photo';

  @override
  String get scoresPhotoAttachedLabel => 'GPS Photo Attached';

  @override
  String get scoresEmptyWorkspace => 'No scores logged in this workspace yet.';

  @override
  String get scoresEmptyPublic => 'No public scores published yet.';

  @override
  String get scoresCopyMarkdownAction => 'Copy Markdown';

  @override
  String get scoresMarkdownCopied => 'Score Markdown copied to clipboard.';

  @override
  String get scoresSharePngAction => 'Share PNG Card';

  @override
  String get scoresOpenPublicLinkAction => 'Public Landing Page';

  @override
  String get scoresPublicLandingTitle => 'Public Score Card';

  @override
  String get scoresSavedMessage => 'Score saved to Cloud Firestore.';

  @override
  String get scoresNotFoundMessage =>
      'Score not found or not publicly available.';

  @override
  String get privacyExact => 'Exact Location';

  @override
  String get privacyCityOnly => 'City Only';

  @override
  String get privacyStripped => 'No Location Data';

  @override
  String get mediaGpsTitle => 'Camera & GPS Studio';

  @override
  String get mediaCaptureCamera => 'Camera';

  @override
  String get mediaCaptureGallery => 'Gallery';

  @override
  String get mediaCaptureSample => 'Sample Ride Photo';

  @override
  String get mediaGpsPrivacyLabel => 'Location Privacy Tier';

  @override
  String get mediaGpsMetadataTitle => 'Spatial Metadata Preview';

  @override
  String get mediaGpsCoordinatesLabel => 'Coordinates';

  @override
  String get mediaGpsGeohashLabel => 'Geohash';

  @override
  String get mediaGpsAddressLabel => 'Address';

  @override
  String get mediaGpsAltitudeAccuracyLabel => 'Altitude / Accuracy';

  @override
  String get mediaGpsRedactedValue => 'Redacted';

  @override
  String get mediaGpsSaveDualAction => 'Save Clean + Watermarked';

  @override
  String get mediaGpsSavedLocalMessage =>
      'Clean & watermarked copies saved locally on device.';

  @override
  String get mediaGpsLocalLibraryTitle => 'Saved Local Captures';

  @override
  String get mediaGpsEmptyLibrary =>
      'Capture or load a photo to inspect live GPS watermarking and privacy redaction.';

  @override
  String get mediaGpsStorageModeLocal => 'Local Device Storage (Spark-free)';

  @override
  String get attentionCenterTitle => 'Attention Center';

  @override
  String get attentionFilterAll => 'All';

  @override
  String get attentionFilterBudgets => 'Budgets';

  @override
  String get attentionFilterNotes => 'Reminders';

  @override
  String get attentionFilterSocial => 'Social';

  @override
  String get attentionMarkAllRead => 'Mark all read';

  @override
  String get attentionEmptyState =>
      'You\'re all caught up! No notifications yet.';

  @override
  String attentionUnreadBadge(int count) {
    return '$count unread';
  }

  @override
  String get attentionSimulateAlert => 'Sync Workspace Alerts';

  @override
  String get auditTrailTitle => 'Workspace Audit Trail';

  @override
  String get auditTrailAction => 'View Audit Trail';

  @override
  String get auditTrailSubtitle =>
      'Immutable history of workspace changes & soft deletes';

  @override
  String get auditTrailEmptyState =>
      'No audit entries recorded in this workspace yet.';

  @override
  String get auditTrailServerBadge => 'Server Ledger';

  @override
  String get auditTrailEmbeddedBadge => 'Embedded Audit';

  @override
  String get auditFilterAll => 'All';

  @override
  String get auditFilterNotes => 'Notes';

  @override
  String get auditFilterBudgets => 'Budgets';

  @override
  String get auditFilterExpenses => 'Expenses';

  @override
  String get auditFilterScores => 'Scores';

  @override
  String get auditOperationCreate => 'CREATE';

  @override
  String get auditOperationUpdate => 'UPDATE';

  @override
  String get auditOperationSoftDelete => 'SOFT_DELETE';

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
  String get scoresCategorySectionTitle => 'What are you scoring?';

  @override
  String get scoresCategoryPlace => 'Place';

  @override
  String get scoresCategoryFood => 'Food';

  @override
  String get scoresCategoryDrink => 'Drink';

  @override
  String get scoresCategoryProduct => 'Product';

  @override
  String get scoresCategoryBook => 'Book';

  @override
  String get scoresCategoryOther => 'Other';

  @override
  String get scoresCategoryAll => 'All';

  @override
  String get scoresCategoryNewChip => 'New';

  @override
  String get scoresCategoryCreateTitle => 'Create Score Category';

  @override
  String get scoresCategoryNameLabel =>
      'Category name (e.g. Podcast, Coffee Gear)';

  @override
  String get scoresCategoryNameError => 'Enter a category name.';

  @override
  String get scoresCategoryIconLabel => 'Icon';

  @override
  String get scoresCategoryColorLabel => 'Accent color';

  @override
  String get scoresCategoryDefaultModeLabel => 'Default rating style';

  @override
  String get scoresCategorySavedMessage =>
      'Custom category saved to Cloud Firestore.';

  @override
  String get scoresModeLabel => 'Rating Style';

  @override
  String get scoresModeRubric => 'Rubric';

  @override
  String get scoresModeLikert => 'Likert 1–5';

  @override
  String get scoresModeBinary => 'Like / Dislike';

  @override
  String get scoresLikertSectionTitle => 'How would you rate it?';

  @override
  String get scoresLikert1 => 'Poor';

  @override
  String get scoresLikert2 => 'Fair';

  @override
  String get scoresLikert3 => 'Good';

  @override
  String get scoresLikert4 => 'Very Good';

  @override
  String get scoresLikert5 => 'Excellent';

  @override
  String get scoresBinarySectionTitle => 'Your verdict';

  @override
  String get scoresBinaryLike => 'Like';

  @override
  String get scoresBinaryDislike => 'Dislike';

  @override
  String get scoresBinaryLikedBadge => 'Liked';

  @override
  String get scoresBinaryDislikedBadge => 'Disliked';

  @override
  String get scoresAddCriterionAction => 'Add Criterion';

  @override
  String get scoresCriterionNameLabel =>
      'Criterion name (e.g. Atmosphere, Value)';

  @override
  String get scoresOptionalPhotoHint =>
      'Optional — attach a photo or GPS stamp';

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
