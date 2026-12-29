import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'rideapp'**
  String get appTitle;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get commonLoading;

  /// No description provided for @commonCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commonCopy;

  /// No description provided for @commonCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get commonCopied;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @workspaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Workspaces'**
  String get workspaceTitle;

  /// No description provided for @workspacePlaceholderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Multi-tenant personal, family, and group workspaces.'**
  String get workspacePlaceholderSubtitle;

  /// No description provided for @workspaceCreateAction.
  ///
  /// In en, this message translates to:
  /// **'New Workspace'**
  String get workspaceCreateAction;

  /// No description provided for @workspaceCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Workspace'**
  String get workspaceCreateTitle;

  /// No description provided for @workspaceNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Workspace Name'**
  String get workspaceNameLabel;

  /// No description provided for @workspaceNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a workspace name'**
  String get workspaceNameError;

  /// No description provided for @workspaceTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Workspace Type'**
  String get workspaceTypeLabel;

  /// No description provided for @workspaceTypePersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get workspaceTypePersonal;

  /// No description provided for @workspaceTypeFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get workspaceTypeFamily;

  /// No description provided for @workspaceTypeGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get workspaceTypeGroup;

  /// No description provided for @workspaceActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get workspaceActiveBadge;

  /// No description provided for @workspaceMembersTab.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get workspaceMembersTab;

  /// No description provided for @workspaceInvitesTab.
  ///
  /// In en, this message translates to:
  /// **'Invites'**
  String get workspaceInvitesTab;

  /// No description provided for @workspaceSettingsTab.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get workspaceSettingsTab;

  /// No description provided for @workspaceOnlineNow.
  ///
  /// In en, this message translates to:
  /// **'Online now'**
  String get workspaceOnlineNow;

  /// No description provided for @workspaceInviteMember.
  ///
  /// In en, this message translates to:
  /// **'Invite Member'**
  String get workspaceInviteMember;

  /// No description provided for @workspaceInviteEmailOptional.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get workspaceInviteEmailOptional;

  /// No description provided for @workspaceInviteRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get workspaceInviteRoleLabel;

  /// No description provided for @workspaceInviteGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate QR Invite'**
  String get workspaceInviteGenerate;

  /// No description provided for @workspaceInviteQrTitle.
  ///
  /// In en, this message translates to:
  /// **'Workspace Invite QR'**
  String get workspaceInviteQrTitle;

  /// No description provided for @workspaceInviteScanHint.
  ///
  /// In en, this message translates to:
  /// **'Scan this QR code or share the invite link to join.'**
  String get workspaceInviteScanHint;

  /// No description provided for @workspaceInviteLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Deep Link'**
  String get workspaceInviteLinkLabel;

  /// No description provided for @workspaceInviteTokenLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite Token'**
  String get workspaceInviteTokenLabel;

  /// No description provided for @workspaceInviteAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Join Workspace'**
  String get workspaceInviteAcceptTitle;

  /// No description provided for @workspaceInviteAcceptButton.
  ///
  /// In en, this message translates to:
  /// **'Accept Invitation'**
  String get workspaceInviteAcceptButton;

  /// No description provided for @workspaceSoftDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Archive Workspace'**
  String get workspaceSoftDeleteAction;

  /// No description provided for @workspaceSoftDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Archive this workspace? Data is soft-deleted and preserved for audit.'**
  String get workspaceSoftDeleteConfirm;

  /// No description provided for @workspaceRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get workspaceRoleOwner;

  /// No description provided for @workspaceRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get workspaceRoleAdmin;

  /// No description provided for @workspaceRoleEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get workspaceRoleEditor;

  /// No description provided for @workspaceRoleViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get workspaceRoleViewer;

  /// No description provided for @workspaceEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No workspaces yet. Create your first workspace to begin.'**
  String get workspaceEmptyState;

  /// No description provided for @socialCommunityTitle.
  ///
  /// In en, this message translates to:
  /// **'Rider Community'**
  String get socialCommunityTitle;

  /// No description provided for @socialFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get socialFollow;

  /// No description provided for @socialFollowingButton.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get socialFollowingButton;

  /// No description provided for @socialNoRidersYet.
  ///
  /// In en, this message translates to:
  /// **'No other riders discovered yet.'**
  String get socialNoRidersYet;

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesTitle;

  /// No description provided for @notesSearchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search notes, tags, or lists...'**
  String get notesSearchPlaceholder;

  /// No description provided for @notesNewAction.
  ///
  /// In en, this message translates to:
  /// **'New Note'**
  String get notesNewAction;

  /// No description provided for @notesCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New Note'**
  String get notesCreateTitle;

  /// No description provided for @notesEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Note'**
  String get notesEditTitle;

  /// No description provided for @notesTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get notesTitleLabel;

  /// No description provided for @notesContentLabel.
  ///
  /// In en, this message translates to:
  /// **'Write markdown note...'**
  String get notesContentLabel;

  /// No description provided for @notesModeText.
  ///
  /// In en, this message translates to:
  /// **'Text Note'**
  String get notesModeText;

  /// No description provided for @notesModeChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get notesModeChecklist;

  /// No description provided for @notesChecklistAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add checklist item...'**
  String get notesChecklistAddHint;

  /// No description provided for @notesPinnedSection.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get notesPinnedSection;

  /// No description provided for @notesOthersSection.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get notesOthersSection;

  /// No description provided for @notesArchivedFilter.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get notesArchivedFilter;

  /// No description provided for @notesActiveFilter.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get notesActiveFilter;

  /// No description provided for @notesAllTags.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notesAllTags;

  /// No description provided for @notesTagHint.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get notesTagHint;

  /// No description provided for @notesColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get notesColorLabel;

  /// No description provided for @notesReminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get notesReminderLabel;

  /// No description provided for @notesReminderNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder set'**
  String get notesReminderNone;

  /// No description provided for @notesReminderClear.
  ///
  /// In en, this message translates to:
  /// **'Clear reminder'**
  String get notesReminderClear;

  /// No description provided for @notesMoveWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Move to Workspace'**
  String get notesMoveWorkspace;

  /// No description provided for @notesMovedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Note moved to target workspace.'**
  String get notesMovedSuccess;

  /// No description provided for @notesSoftDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Soft-delete this note? It will be hidden and preserved for audit.'**
  String get notesSoftDeleteConfirm;

  /// No description provided for @notesEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No notes in this workspace yet. Tap New Note to capture one.'**
  String get notesEmptyState;

  /// No description provided for @notesPinTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pin note'**
  String get notesPinTooltip;

  /// No description provided for @notesArchiveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Archive note'**
  String get notesArchiveTooltip;

  /// No description provided for @voiceListening.
  ///
  /// In en, this message translates to:
  /// **'Listening... speak now'**
  String get voiceListening;

  /// No description provided for @voiceStartTooltip.
  ///
  /// In en, this message translates to:
  /// **'Voice to text'**
  String get voiceStartTooltip;

  /// No description provided for @voiceStopTooltip.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get voiceStopTooltip;

  /// No description provided for @voicePrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'Audio is transcribed on-device and purged immediately.'**
  String get voicePrivacyHint;

  /// No description provided for @voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'On-device speech recognition is unavailable on this device.'**
  String get voiceUnavailable;

  /// No description provided for @syncStatusOnline.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncStatusOnline;

  /// No description provided for @syncStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncStatusOffline;

  /// No description provided for @syncPendingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} queued'**
  String syncPendingCount(int count);

  /// No description provided for @budgetsLedgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Expenses & Balances'**
  String get budgetsLedgerTitle;

  /// No description provided for @budgetsTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgetsTabOverview;

  /// No description provided for @budgetsTabExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get budgetsTabExpenses;

  /// No description provided for @budgetsTabBalances.
  ///
  /// In en, this message translates to:
  /// **'Balances'**
  String get budgetsTabBalances;

  /// No description provided for @budgetsSetCapAction.
  ///
  /// In en, this message translates to:
  /// **'Set Budget Cap'**
  String get budgetsSetCapAction;

  /// No description provided for @budgetsMonthlyCapLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly Cap'**
  String get budgetsMonthlyCapLabel;

  /// No description provided for @budgetsThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Alert Threshold (%)'**
  String get budgetsThresholdLabel;

  /// No description provided for @budgetsGlobalLabel.
  ///
  /// In en, this message translates to:
  /// **'All Categories (Global)'**
  String get budgetsGlobalLabel;

  /// No description provided for @budgetsCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get budgetsCategoryLabel;

  /// No description provided for @budgetsWarningNearLimit.
  ///
  /// In en, this message translates to:
  /// **'Near limit (≥ 85%)'**
  String get budgetsWarningNearLimit;

  /// No description provided for @budgetsAlertExceeded.
  ///
  /// In en, this message translates to:
  /// **'Budget exceeded!'**
  String get budgetsAlertExceeded;

  /// No description provided for @budgetsEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No monthly budgets configured yet.'**
  String get budgetsEmptyState;

  /// No description provided for @expensesAddAction.
  ///
  /// In en, this message translates to:
  /// **'Log Expense'**
  String get expensesAddAction;

  /// No description provided for @expensesCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Log Split Expense'**
  String get expensesCreateTitle;

  /// No description provided for @expensesDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get expensesDescriptionLabel;

  /// No description provided for @expensesDescriptionError.
  ///
  /// In en, this message translates to:
  /// **'Enter an expense description'**
  String get expensesDescriptionError;

  /// No description provided for @expensesAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get expensesAmountLabel;

  /// No description provided for @expensesAmountError.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive amount'**
  String get expensesAmountError;

  /// No description provided for @expensesCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get expensesCurrencyLabel;

  /// No description provided for @expensesExchangeRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Exchange Rate'**
  String get expensesExchangeRateLabel;

  /// No description provided for @expensesBaseEquivalent.
  ///
  /// In en, this message translates to:
  /// **'Base total'**
  String get expensesBaseEquivalent;

  /// No description provided for @expensesPaidByLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get expensesPaidByLabel;

  /// No description provided for @expensesSplitTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Split Mode'**
  String get expensesSplitTypeLabel;

  /// No description provided for @expensesSplitEqual.
  ///
  /// In en, this message translates to:
  /// **'Equal'**
  String get expensesSplitEqual;

  /// No description provided for @expensesSplitExact.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get expensesSplitExact;

  /// No description provided for @expensesSplitPercentage.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get expensesSplitPercentage;

  /// No description provided for @expensesSplitShares.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get expensesSplitShares;

  /// No description provided for @expensesEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No expenses recorded in this workspace yet.'**
  String get expensesEmptyState;

  /// No description provided for @balancesSimplifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'Simplified Debts'**
  String get balancesSimplifiedTitle;

  /// No description provided for @balancesAllSettled.
  ///
  /// In en, this message translates to:
  /// **'All balances are settled!'**
  String get balancesAllSettled;

  /// No description provided for @balancesOwes.
  ///
  /// In en, this message translates to:
  /// **'owes'**
  String get balancesOwes;

  /// No description provided for @balancesSettlementHistory.
  ///
  /// In en, this message translates to:
  /// **'Settlement History'**
  String get balancesSettlementHistory;

  /// No description provided for @debtSettlementAction.
  ///
  /// In en, this message translates to:
  /// **'Settle Up'**
  String get debtSettlementAction;

  /// No description provided for @settlementRecordedMessage.
  ///
  /// In en, this message translates to:
  /// **'Settlement recorded in Cloud Firestore.'**
  String get settlementRecordedMessage;

  /// No description provided for @settlementNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment note (optional)'**
  String get settlementNoteLabel;

  /// No description provided for @settlementAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Settlement Amount'**
  String get settlementAmountLabel;

  /// No description provided for @scoreCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Score & Review'**
  String get scoreCardTitle;

  /// No description provided for @shareCardAction.
  ///
  /// In en, this message translates to:
  /// **'Share Score Card'**
  String get shareCardAction;

  /// No description provided for @scoresFeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Scores & Reviews'**
  String get scoresFeedTitle;

  /// No description provided for @scoresTabWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get scoresTabWorkspace;

  /// No description provided for @scoresTabPublic.
  ///
  /// In en, this message translates to:
  /// **'Public Feed'**
  String get scoresTabPublic;

  /// No description provided for @scoresCreateAction.
  ///
  /// In en, this message translates to:
  /// **'New Score'**
  String get scoresCreateAction;

  /// No description provided for @scoresCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Score & Review'**
  String get scoresCreateTitle;

  /// No description provided for @scoresTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Ride / Spot Title'**
  String get scoresTitleLabel;

  /// No description provided for @scoresTitleError.
  ///
  /// In en, this message translates to:
  /// **'Enter a title for this score'**
  String get scoresTitleError;

  /// No description provided for @scoresReviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Review notes (optional)'**
  String get scoresReviewLabel;

  /// No description provided for @scoresOverallLabel.
  ///
  /// In en, this message translates to:
  /// **'Overall Score'**
  String get scoresOverallLabel;

  /// No description provided for @scoresRubricTitle.
  ///
  /// In en, this message translates to:
  /// **'Weighted Rubric (1.0 - 10.0)'**
  String get scoresRubricTitle;

  /// No description provided for @scoresWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get scoresWeightLabel;

  /// No description provided for @scoresVisibilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Visibility Scope'**
  String get scoresVisibilityLabel;

  /// No description provided for @scoresVisibilityPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get scoresVisibilityPrivate;

  /// No description provided for @scoresVisibilityGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get scoresVisibilityGroup;

  /// No description provided for @scoresVisibilityPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get scoresVisibilityPublic;

  /// No description provided for @scoresAttachPhotoAction.
  ///
  /// In en, this message translates to:
  /// **'Capture / Attach GPS Photo'**
  String get scoresAttachPhotoAction;

  /// No description provided for @scoresPhotoAttachedLabel.
  ///
  /// In en, this message translates to:
  /// **'GPS Photo Attached'**
  String get scoresPhotoAttachedLabel;

  /// No description provided for @scoresEmptyWorkspace.
  ///
  /// In en, this message translates to:
  /// **'No scores logged in this workspace yet.'**
  String get scoresEmptyWorkspace;

  /// No description provided for @scoresEmptyPublic.
  ///
  /// In en, this message translates to:
  /// **'No public scores published yet.'**
  String get scoresEmptyPublic;

  /// No description provided for @scoresCopyMarkdownAction.
  ///
  /// In en, this message translates to:
  /// **'Copy Markdown'**
  String get scoresCopyMarkdownAction;

  /// No description provided for @scoresMarkdownCopied.
  ///
  /// In en, this message translates to:
  /// **'Score Markdown copied to clipboard.'**
  String get scoresMarkdownCopied;

  /// No description provided for @scoresSharePngAction.
  ///
  /// In en, this message translates to:
  /// **'Share PNG Card'**
  String get scoresSharePngAction;

  /// No description provided for @scoresOpenPublicLinkAction.
  ///
  /// In en, this message translates to:
  /// **'Public Landing Page'**
  String get scoresOpenPublicLinkAction;

  /// No description provided for @scoresPublicLandingTitle.
  ///
  /// In en, this message translates to:
  /// **'Public Score Card'**
  String get scoresPublicLandingTitle;

  /// No description provided for @scoresSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Score saved to Cloud Firestore.'**
  String get scoresSavedMessage;

  /// No description provided for @scoresNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'Score not found or not publicly available.'**
  String get scoresNotFoundMessage;

  /// No description provided for @privacyExact.
  ///
  /// In en, this message translates to:
  /// **'Exact Location'**
  String get privacyExact;

  /// No description provided for @privacyCityOnly.
  ///
  /// In en, this message translates to:
  /// **'City Only'**
  String get privacyCityOnly;

  /// No description provided for @privacyStripped.
  ///
  /// In en, this message translates to:
  /// **'No Location Data'**
  String get privacyStripped;

  /// No description provided for @mediaGpsTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera & GPS Studio'**
  String get mediaGpsTitle;

  /// No description provided for @mediaCaptureCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get mediaCaptureCamera;

  /// No description provided for @mediaCaptureGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get mediaCaptureGallery;

  /// No description provided for @mediaCaptureSample.
  ///
  /// In en, this message translates to:
  /// **'Sample Ride Photo'**
  String get mediaCaptureSample;

  /// No description provided for @mediaGpsPrivacyLabel.
  ///
  /// In en, this message translates to:
  /// **'Location Privacy Tier'**
  String get mediaGpsPrivacyLabel;

  /// No description provided for @mediaGpsMetadataTitle.
  ///
  /// In en, this message translates to:
  /// **'Spatial Metadata Preview'**
  String get mediaGpsMetadataTitle;

  /// No description provided for @mediaGpsCoordinatesLabel.
  ///
  /// In en, this message translates to:
  /// **'Coordinates'**
  String get mediaGpsCoordinatesLabel;

  /// No description provided for @mediaGpsGeohashLabel.
  ///
  /// In en, this message translates to:
  /// **'Geohash'**
  String get mediaGpsGeohashLabel;

  /// No description provided for @mediaGpsAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get mediaGpsAddressLabel;

  /// No description provided for @mediaGpsAltitudeAccuracyLabel.
  ///
  /// In en, this message translates to:
  /// **'Altitude / Accuracy'**
  String get mediaGpsAltitudeAccuracyLabel;

  /// No description provided for @mediaGpsRedactedValue.
  ///
  /// In en, this message translates to:
  /// **'Redacted'**
  String get mediaGpsRedactedValue;

  /// No description provided for @mediaGpsSaveDualAction.
  ///
  /// In en, this message translates to:
  /// **'Save Clean + Watermarked'**
  String get mediaGpsSaveDualAction;

  /// No description provided for @mediaGpsSavedLocalMessage.
  ///
  /// In en, this message translates to:
  /// **'Clean & watermarked copies saved locally on device.'**
  String get mediaGpsSavedLocalMessage;

  /// No description provided for @mediaGpsLocalLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved Local Captures'**
  String get mediaGpsLocalLibraryTitle;

  /// No description provided for @mediaGpsEmptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'Capture or load a photo to inspect live GPS watermarking and privacy redaction.'**
  String get mediaGpsEmptyLibrary;

  /// No description provided for @mediaGpsStorageModeLocal.
  ///
  /// In en, this message translates to:
  /// **'Local Device Storage (Spark-free)'**
  String get mediaGpsStorageModeLocal;

  /// No description provided for @attentionCenterTitle.
  ///
  /// In en, this message translates to:
  /// **'Attention Center'**
  String get attentionCenterTitle;

  /// No description provided for @attentionFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get attentionFilterAll;

  /// No description provided for @attentionFilterBudgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get attentionFilterBudgets;

  /// No description provided for @attentionFilterNotes.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get attentionFilterNotes;

  /// No description provided for @attentionFilterSocial.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get attentionFilterSocial;

  /// No description provided for @attentionMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get attentionMarkAllRead;

  /// No description provided for @attentionEmptyState.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up! No notifications yet.'**
  String get attentionEmptyState;

  /// No description provided for @attentionUnreadBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String attentionUnreadBadge(int count);

  /// No description provided for @attentionSimulateAlert.
  ///
  /// In en, this message translates to:
  /// **'Sync Workspace Alerts'**
  String get attentionSimulateAlert;

  /// No description provided for @auditTrailTitle.
  ///
  /// In en, this message translates to:
  /// **'Workspace Audit Trail'**
  String get auditTrailTitle;

  /// No description provided for @auditTrailAction.
  ///
  /// In en, this message translates to:
  /// **'View Audit Trail'**
  String get auditTrailAction;

  /// No description provided for @auditTrailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Immutable history of workspace changes & soft deletes'**
  String get auditTrailSubtitle;

  /// No description provided for @auditTrailEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No audit entries recorded in this workspace yet.'**
  String get auditTrailEmptyState;

  /// No description provided for @auditTrailServerBadge.
  ///
  /// In en, this message translates to:
  /// **'Server Ledger'**
  String get auditTrailServerBadge;

  /// No description provided for @auditTrailEmbeddedBadge.
  ///
  /// In en, this message translates to:
  /// **'Embedded Audit'**
  String get auditTrailEmbeddedBadge;

  /// No description provided for @auditFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get auditFilterAll;

  /// No description provided for @auditFilterNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get auditFilterNotes;

  /// No description provided for @auditFilterBudgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get auditFilterBudgets;

  /// No description provided for @auditFilterExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get auditFilterExpenses;

  /// No description provided for @auditFilterScores.
  ///
  /// In en, this message translates to:
  /// **'Scores'**
  String get auditFilterScores;

  /// No description provided for @auditOperationCreate.
  ///
  /// In en, this message translates to:
  /// **'CREATE'**
  String get auditOperationCreate;

  /// No description provided for @auditOperationUpdate.
  ///
  /// In en, this message translates to:
  /// **'UPDATE'**
  String get auditOperationUpdate;

  /// No description provided for @auditOperationSoftDelete.
  ///
  /// In en, this message translates to:
  /// **'SOFT_DELETE'**
  String get auditOperationSoftDelete;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authCreateAccount;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your account'**
  String get authSignInSubtitle;

  /// No description provided for @authCreateAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account to sync workspaces, notes & budgets'**
  String get authCreateAccountSubtitle;

  /// No description provided for @authFullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get authFullNameLabel;

  /// No description provided for @authFullNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get authFullNameError;

  /// No description provided for @authEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmailLabel;

  /// No description provided for @authEmailError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get authEmailError;

  /// No description provided for @authPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPasswordLabel;

  /// No description provided for @authPasswordError.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get authPasswordError;

  /// No description provided for @authOr.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get authOr;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authContinueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as Guest'**
  String get authContinueAsGuest;

  /// No description provided for @authSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get authSignOut;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileSettingsTab.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get profileSettingsTab;

  /// No description provided for @profileSyncedFirestore.
  ///
  /// In en, this message translates to:
  /// **'Synced with Cloud Firestore'**
  String get profileSyncedFirestore;

  /// No description provided for @profileAuthSessionOnly.
  ///
  /// In en, this message translates to:
  /// **'Guest session (not synced)'**
  String get profileAuthSessionOnly;

  /// No description provided for @profileFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get profileFollowing;

  /// No description provided for @profileFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get profileFollowers;

  /// No description provided for @profileLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileLanguageLabel;

  /// No description provided for @profileLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get profileLanguageEnglish;

  /// No description provided for @profileLanguageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get profileLanguageSpanish;

  /// No description provided for @profileBaseCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Base Currency'**
  String get profileBaseCurrencyLabel;

  /// No description provided for @profileGpsPrivacyLabel.
  ///
  /// In en, this message translates to:
  /// **'Default GPS Privacy'**
  String get profileGpsPrivacyLabel;

  /// No description provided for @profilePreferencesSaved.
  ///
  /// In en, this message translates to:
  /// **'Preferences saved to Cloud Firestore.'**
  String get profilePreferencesSaved;

  /// No description provided for @scoresCategorySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'What are you scoring?'**
  String get scoresCategorySectionTitle;

  /// No description provided for @scoresCategoryPlace.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get scoresCategoryPlace;

  /// No description provided for @scoresCategoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get scoresCategoryFood;

  /// No description provided for @scoresCategoryDrink.
  ///
  /// In en, this message translates to:
  /// **'Drink'**
  String get scoresCategoryDrink;

  /// No description provided for @scoresCategoryProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get scoresCategoryProduct;

  /// No description provided for @scoresCategoryBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get scoresCategoryBook;

  /// No description provided for @scoresCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get scoresCategoryOther;

  /// No description provided for @scoresCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get scoresCategoryAll;

  /// No description provided for @scoresCategoryNewChip.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get scoresCategoryNewChip;

  /// No description provided for @scoresCategoryCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Score Category'**
  String get scoresCategoryCreateTitle;

  /// No description provided for @scoresCategoryNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Category name (e.g. Podcast, Coffee Gear)'**
  String get scoresCategoryNameLabel;

  /// No description provided for @scoresCategoryNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a category name.'**
  String get scoresCategoryNameError;

  /// No description provided for @scoresCategoryIconLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get scoresCategoryIconLabel;

  /// No description provided for @scoresCategoryColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get scoresCategoryColorLabel;

  /// No description provided for @scoresCategoryDefaultModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Default rating style'**
  String get scoresCategoryDefaultModeLabel;

  /// No description provided for @scoresCategorySavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Custom category saved to Cloud Firestore.'**
  String get scoresCategorySavedMessage;

  /// No description provided for @scoresModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Rating Style'**
  String get scoresModeLabel;

  /// No description provided for @scoresModeRubric.
  ///
  /// In en, this message translates to:
  /// **'Rubric'**
  String get scoresModeRubric;

  /// No description provided for @scoresModeLikert.
  ///
  /// In en, this message translates to:
  /// **'Likert 1–5'**
  String get scoresModeLikert;

  /// No description provided for @scoresModeBinary.
  ///
  /// In en, this message translates to:
  /// **'Like / Dislike'**
  String get scoresModeBinary;

  /// No description provided for @scoresLikertSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'How would you rate it?'**
  String get scoresLikertSectionTitle;

  /// No description provided for @scoresLikert1.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get scoresLikert1;

  /// No description provided for @scoresLikert2.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get scoresLikert2;

  /// No description provided for @scoresLikert3.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get scoresLikert3;

  /// No description provided for @scoresLikert4.
  ///
  /// In en, this message translates to:
  /// **'Very Good'**
  String get scoresLikert4;

  /// No description provided for @scoresLikert5.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get scoresLikert5;

  /// No description provided for @scoresBinarySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your verdict'**
  String get scoresBinarySectionTitle;

  /// No description provided for @scoresBinaryLike.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get scoresBinaryLike;

  /// No description provided for @scoresBinaryDislike.
  ///
  /// In en, this message translates to:
  /// **'Dislike'**
  String get scoresBinaryDislike;

  /// No description provided for @scoresBinaryLikedBadge.
  ///
  /// In en, this message translates to:
  /// **'Liked'**
  String get scoresBinaryLikedBadge;

  /// No description provided for @scoresBinaryDislikedBadge.
  ///
  /// In en, this message translates to:
  /// **'Disliked'**
  String get scoresBinaryDislikedBadge;

  /// No description provided for @scoresAddCriterionAction.
  ///
  /// In en, this message translates to:
  /// **'Add Criterion'**
  String get scoresAddCriterionAction;

  /// No description provided for @scoresCriterionNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Criterion name (e.g. Atmosphere, Value)'**
  String get scoresCriterionNameLabel;

  /// No description provided for @scoresOptionalPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Optional — attach a photo or GPS stamp'**
  String get scoresOptionalPhotoHint;

  /// No description provided for @profileEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get profileEditTitle;

  /// No description provided for @profileUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Profile updated in Cloud Firestore.'**
  String get profileUpdatedMessage;

  /// No description provided for @navWorkspaces.
  ///
  /// In en, this message translates to:
  /// **'Workspaces'**
  String get navWorkspaces;

  /// No description provided for @navNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get navNotes;

  /// No description provided for @navBudgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get navBudgets;

  /// No description provided for @navScores.
  ///
  /// In en, this message translates to:
  /// **'Scores'**
  String get navScores;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @moduleComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for upcoming sprint'**
  String get moduleComingSoon;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
