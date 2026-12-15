import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// The app name shown in the title bar and home screen.
  ///
  /// In en, this message translates to:
  /// **'My Gamiya'**
  String get appName;

  /// Short product description shown on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Transparent rotating savings groups'**
  String get appTagline;

  /// Heading of the placeholder home screen.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Gamiya'**
  String get homeWelcomeTitle;

  /// One-sentence explanation of what the app does.
  ///
  /// In en, this message translates to:
  /// **'Track who paid, who is due and who receives the payout — without moving any money through the app.'**
  String get homeWelcomeBody;

  /// Label of the card that reports the Supabase connection state.
  ///
  /// In en, this message translates to:
  /// **'Backend connection'**
  String get backendStatusTitle;

  /// Shown while the ping request is in flight.
  ///
  /// In en, this message translates to:
  /// **'Checking connection…'**
  String get backendStatusLoading;

  /// Shown when the ping RPC succeeded.
  ///
  /// In en, this message translates to:
  /// **'Connected to the backend'**
  String get backendStatusConnected;

  /// Shown when the ping RPC failed.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the backend'**
  String get backendStatusFailed;

  /// Label of the button that retries a failed request.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// Message for network and timeout failures.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get errorNetwork;

  /// Message for authentication and authorization failures.
  ///
  /// In en, this message translates to:
  /// **'Your session is not valid. Please sign in again.'**
  String get errorAuth;

  /// Message for invalid input rejected by the backend.
  ///
  /// In en, this message translates to:
  /// **'Some of the entered data is not valid.'**
  String get errorValidation;

  /// Message for missing rows and unknown routes.
  ///
  /// In en, this message translates to:
  /// **'The requested item was not found.'**
  String get errorNotFound;

  /// Message for unexpected server errors.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Please try again.'**
  String get errorServer;

  /// Fallback message for errors the app cannot classify.
  ///
  /// In en, this message translates to:
  /// **'Something unexpected happened. Please try again.'**
  String get errorUnknown;

  /// Heading shown above an error message.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorTitle;

  /// Title of the authenticated home screen.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// Localized Gamiya app text: myGamiyasTitle.
  ///
  /// In en, this message translates to:
  /// **'My gamiyas'**
  String get myGamiyasTitle;

  /// Localized Gamiya app text: gamiyaEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a savings group'**
  String get gamiyaEmptyTitle;

  /// Localized Gamiya app text: gamiyaEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a gamiya and invite people to join.'**
  String get gamiyaEmptyBody;

  /// Localized Gamiya app text: createGamiyaAction.
  ///
  /// In en, this message translates to:
  /// **'Create gamiya'**
  String get createGamiyaAction;

  /// Localized Gamiya app text: joinGamiyaAction.
  ///
  /// In en, this message translates to:
  /// **'Join with an invite code'**
  String get joinGamiyaAction;

  /// Localized Gamiya app text: createGamiyaTitle.
  ///
  /// In en, this message translates to:
  /// **'New gamiya'**
  String get createGamiyaTitle;

  /// Localized Gamiya app text: wizardStepName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get wizardStepName;

  /// Localized Gamiya app text: wizardStepContribution.
  ///
  /// In en, this message translates to:
  /// **'Contribution'**
  String get wizardStepContribution;

  /// Localized Gamiya app text: wizardStepSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule and order'**
  String get wizardStepSchedule;

  /// Localized Gamiya app text: wizardStepReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get wizardStepReview;

  /// Localized Gamiya app text: gamiyaNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Gamiya name'**
  String get gamiyaNameLabel;

  /// Localized Gamiya app text: gamiyaNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name between 1 and 80 characters.'**
  String get gamiyaNameRequired;

  /// Localized Gamiya app text: gamiyaAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Contribution in Egyptian pounds'**
  String get gamiyaAmountLabel;

  /// Localized Gamiya app text: gamiyaAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero with at most two decimals.'**
  String get gamiyaAmountInvalid;

  /// Localized Gamiya app text: gamiyaFrequencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Contribution frequency'**
  String get gamiyaFrequencyLabel;

  /// Localized Gamiya app text: frequencyWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get frequencyWeekly;

  /// Localized Gamiya app text: frequencyBiweekly.
  ///
  /// In en, this message translates to:
  /// **'Every two weeks'**
  String get frequencyBiweekly;

  /// Localized Gamiya app text: frequencyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get frequencyMonthly;

  /// Localized Gamiya app text: gamiyaStartDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get gamiyaStartDateLabel;

  /// Localized Gamiya app text: gamiyaPayoutOrderLabel.
  ///
  /// In en, this message translates to:
  /// **'Payout order'**
  String get gamiyaPayoutOrderLabel;

  /// Localized Gamiya app text: payoutManual.
  ///
  /// In en, this message translates to:
  /// **'Choose later'**
  String get payoutManual;

  /// Localized Gamiya app text: payoutRandom.
  ///
  /// In en, this message translates to:
  /// **'Random draw later'**
  String get payoutRandom;

  /// Localized Gamiya app text: maxMembersLabel.
  ///
  /// In en, this message translates to:
  /// **'Maximum members (including organizer)'**
  String get maxMembersLabel;

  /// Localized Gamiya app text: wizardNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get wizardNext;

  /// Localized Gamiya app text: wizardBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get wizardBack;

  /// Localized Gamiya app text: wizardCreate.
  ///
  /// In en, this message translates to:
  /// **'Create gamiya'**
  String get wizardCreate;

  /// Localized Gamiya app text: gamiyaDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Gamiya details'**
  String get gamiyaDetailsTitle;

  /// Localized Gamiya app text: membersTitle.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get membersTitle;

  /// Localized Gamiya app text: organizerRole.
  ///
  /// In en, this message translates to:
  /// **'Organizer'**
  String get organizerRole;

  /// Localized Gamiya app text: memberRole.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get memberRole;

  /// Localized Gamiya app text: inviteAction.
  ///
  /// In en, this message translates to:
  /// **'Create and share invite code'**
  String get inviteAction;

  /// Localized Gamiya app text: inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get inviteCodeLabel;

  /// No description provided for @inviteCreatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Invite code: {code}'**
  String inviteCreatedMessage(String code);

  /// No description provided for @inviteShareMessage.
  ///
  /// In en, this message translates to:
  /// **'Join “{name}” on Gamiya. Use this invite code: {code}'**
  String inviteShareMessage(String name, String code);

  /// Localized Gamiya app text: joinGamiyaTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a gamiya'**
  String get joinGamiyaTitle;

  /// Localized Gamiya app text: inviteCodeInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get inviteCodeInputLabel;

  /// Localized Gamiya app text: joinGamiyaSubmit.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinGamiyaSubmit;

  /// Localized Gamiya app text: leaveGamiyaAction.
  ///
  /// In en, this message translates to:
  /// **'Leave gamiya'**
  String get leaveGamiyaAction;

  /// Localized Gamiya app text: removeMemberAction.
  ///
  /// In en, this message translates to:
  /// **'Remove member'**
  String get removeMemberAction;

  /// Localized Gamiya app text: cancelGamiyaAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel gamiya'**
  String get cancelGamiyaAction;

  /// Localized Gamiya app text: gamiyaCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Gamiya cancelled.'**
  String get gamiyaCancelledMessage;

  /// Localized Gamiya app text: gamiyaJoinedMessage.
  ///
  /// In en, this message translates to:
  /// **'You joined the gamiya.'**
  String get gamiyaJoinedMessage;

  /// Localized Gamiya app text: gamiyaNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'The requested gamiya was not found.'**
  String get gamiyaNotFoundMessage;

  /// Localized Gamiya app text: gamiyaFullMessage.
  ///
  /// In en, this message translates to:
  /// **'This gamiya has reached its member limit.'**
  String get gamiyaFullMessage;

  /// Localized Gamiya app text: inviteInvalidMessage.
  ///
  /// In en, this message translates to:
  /// **'This invite code is invalid, expired, or revoked.'**
  String get inviteInvalidMessage;

  /// Localized Gamiya app text: gamiyaPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to do that.'**
  String get gamiyaPermissionMessage;

  /// Localized Gamiya app text: gamiyaMutationError.
  ///
  /// In en, this message translates to:
  /// **'The action could not be completed. Try again.'**
  String get gamiyaMutationError;

  /// Localized Gamiya app text: gamiyaStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get gamiyaStatusDraft;

  /// Localized Gamiya app text: gamiyaStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get gamiyaStatusCancelled;

  /// Localized Gamiya app text: gamiyaStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get gamiyaStatusActive;

  /// Localized Gamiya app text: gamiyaStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get gamiyaStatusCompleted;

  /// Localized Gamiya app text: gamiyaLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load gamiyas.'**
  String get gamiyaLoadError;

  /// Localized Gamiya app text: gamiyaContribution.
  ///
  /// In en, this message translates to:
  /// **'Contribution'**
  String get gamiyaContribution;

  /// No description provided for @gamiyaMembersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String gamiyaMembersCount(int count);

  /// Title of the login screen.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginTitle;

  /// Heading shown on the login screen.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get loginHeading;

  /// Title of the registration screen.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registerTitle;

  /// Heading shown on the registration screen.
  ///
  /// In en, this message translates to:
  /// **'Join Gamiya'**
  String get registerHeading;

  /// Email input label.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// Validation message for an empty email field.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address.'**
  String get emailRequired;

  /// Validation message for an invalid email address.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get emailInvalid;

  /// Password input label.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// Validation message for an empty password field.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get passwordRequired;

  /// Registration password length validation.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get passwordTooShort;

  /// Password confirmation input label.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPasswordLabel;

  /// Validation message for mismatched passwords.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordsDoNotMatch;

  /// Profile display name input label.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayNameLabel;

  /// Validation message for an empty display name.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get displayNameRequired;

  /// Validation message for an overlong display name.
  ///
  /// In en, this message translates to:
  /// **'Use 80 characters or fewer.'**
  String get displayNameTooLong;

  /// Optional phone input label.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneLabel;

  /// Indicates that phone number is optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get phoneOptional;

  /// Validation message for an overlong phone number.
  ///
  /// In en, this message translates to:
  /// **'Use 32 characters or fewer.'**
  String get phoneTooLong;

  /// Button label to sign in.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginAction;

  /// Button label to create an account.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registerAction;

  /// Link from login to registration.
  ///
  /// In en, this message translates to:
  /// **'Create a new account'**
  String get createAccountAction;

  /// Link from registration to login.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get haveAccountAction;

  /// Title of the profile screen.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get profileTitle;

  /// Navigation action to open profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileAction;

  /// Profile language selection label.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// Arabic language option.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// English language option.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Local theme preference label.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get themeLabel;

  /// Use system theme.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// Use light theme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Use dark theme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Save profile edits.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveAction;

  /// Sign out of the current account.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOutAction;

  /// Backend error when the registration metadata has no display name.
  ///
  /// In en, this message translates to:
  /// **'Enter your name to create an account.'**
  String get profileDisplayNameRequiredError;

  /// Localized Gamiya app text: inviteCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Example: AB12CD34'**
  String get inviteCodeHint;

  /// Localized Gamiya app text: memberUnknownName.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get memberUnknownName;

  /// Localized Gamiya app text: gamiyaCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Do you want to cancel this gamiya?'**
  String get gamiyaCancelConfirm;

  /// Localized Gamiya app text: gamiyaLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Do you want to leave this gamiya?'**
  String get gamiyaLeaveConfirm;

  /// Localized Gamiya app text: confirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmAction;

  /// Title for the payout schedule screen.
  ///
  /// In en, this message translates to:
  /// **'Payout schedule'**
  String get scheduleTitle;

  /// Manual payout ordering instruction.
  ///
  /// In en, this message translates to:
  /// **'Drag members to choose who receives the pot first.'**
  String get payoutOrderInstruction;

  /// Action to persist the manual payout order.
  ///
  /// In en, this message translates to:
  /// **'Save payout order'**
  String get payoutOrderSave;

  /// Confirmation that the manual payout order was saved.
  ///
  /// In en, this message translates to:
  /// **'Payout order saved.'**
  String get payoutOrderSaved;

  /// Starts the draft gamiya.
  ///
  /// In en, this message translates to:
  /// **'Start gamiya'**
  String get startGamiyaAction;

  /// Confirmation dialog title before starting.
  ///
  /// In en, this message translates to:
  /// **'Start this gamiya?'**
  String get startGamiyaConfirmTitle;

  /// Explains the effects of starting a gamiya.
  ///
  /// In en, this message translates to:
  /// **'Starting creates the full payout schedule and locks the member list. You cannot change the order or members afterward.'**
  String get startGamiyaConfirmBody;

  /// Heading for the persisted random draw result.
  ///
  /// In en, this message translates to:
  /// **'Random draw result'**
  String get scheduleDrawTitle;

  /// Heading for a manually saved payout order.
  ///
  /// In en, this message translates to:
  /// **'Saved payout order'**
  String get scheduleManualTitle;

  /// One-based payout round label.
  ///
  /// In en, this message translates to:
  /// **'Round {round}'**
  String scheduleRoundLabel(int round);

  /// Label for the member receiving a round.
  ///
  /// In en, this message translates to:
  /// **'Recipient'**
  String get scheduleRecipientLabel;

  /// Label for a round's due date.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get scheduleDueDateLabel;

  /// Status for the active round.
  ///
  /// In en, this message translates to:
  /// **'Current round'**
  String get scheduleStatusActive;

  /// Status for a future round.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get scheduleStatusUpcoming;

  /// Status for a completed round.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get scheduleStatusCompleted;

  /// Opens the gamiya payout schedule.
  ///
  /// In en, this message translates to:
  /// **'View schedule'**
  String get scheduleOpenAction;

  /// Schedule empty state.
  ///
  /// In en, this message translates to:
  /// **'The schedule is not available yet.'**
  String get scheduleEmpty;

  /// Schedule loading error fallback.
  ///
  /// In en, this message translates to:
  /// **'Could not load the payout schedule.'**
  String get scheduleLoadError;

  /// Explains that manual order must be saved before start.
  ///
  /// In en, this message translates to:
  /// **'Save the complete member order before starting.'**
  String get payoutOrderRequiredError;

  /// Start validation for the minimum member count.
  ///
  /// In en, this message translates to:
  /// **'At least three members are required to start.'**
  String get minimumMembersRequiredError;

  /// Explains random payout resolution before start.
  ///
  /// In en, this message translates to:
  /// **'A secure random draw will determine the order when you start.'**
  String get payoutRandomWillReveal;

  /// Message shown to members before the organizer starts.
  ///
  /// In en, this message translates to:
  /// **'The organizer will choose the payout order before starting.'**
  String get payoutOrderWaitingOrganizer;

  /// Title of the round contribution detail screen.
  ///
  /// In en, this message translates to:
  /// **'Round {round} Contributions'**
  String contributionRoundTitle(int round);

  /// Error message when contributions fail to load.
  ///
  /// In en, this message translates to:
  /// **'Could not load contributions.'**
  String get contributionLoadError;

  /// Empty state for contributions list.
  ///
  /// In en, this message translates to:
  /// **'No contributions in this round yet.'**
  String get contributionEmpty;

  /// Label for contribution progress bar.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get contributionProgress;

  /// Contribution status: pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get contributionStatusPending;

  /// Contribution status: claimed by member.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get contributionStatusClaimed;

  /// Contribution status: confirmed by organizer/recipient.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get contributionStatusConfirmed;

  /// Contribution status: rejected, awaiting re-claim.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get contributionStatusRejected;

  /// Label for rejection reason display.
  ///
  /// In en, this message translates to:
  /// **'Rejection reason'**
  String get contributionRejectReason;

  /// Label for overdue contributions.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get contributionOverdue;

  /// Button label for member to claim payment.
  ///
  /// In en, this message translates to:
  /// **'I paid'**
  String get contributionClaimAction;

  /// Button label for organizer/recipient to confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm receipt'**
  String get contributionConfirmAction;

  /// Button label to reject a claimed contribution.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get contributionRejectAction;

  /// Dialog title for rejecting a contribution.
  ///
  /// In en, this message translates to:
  /// **'Reject contribution'**
  String get contributionRejectTitle;

  /// Generic error for contribution actions.
  ///
  /// In en, this message translates to:
  /// **'The action could not be completed. Try again.'**
  String get contributionActionError;

  /// Generic cancel button label.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// Title of the outstanding dues section on home.
  ///
  /// In en, this message translates to:
  /// **'My dues'**
  String get myDuesTitle;

  /// Empty state when the user has no outstanding dues.
  ///
  /// In en, this message translates to:
  /// **'No outstanding dues.'**
  String get myDuesEmpty;

  /// Title of the notification center screen.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// Empty state of the notification center.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get notificationsEmpty;

  /// Error when notifications fail to load.
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications.'**
  String get notificationsLoadError;

  /// Button to enable push notifications.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get notificationEnableAction;

  /// Section title for notification settings in profile.
  ///
  /// In en, this message translates to:
  /// **'Notifications & reminders'**
  String get notificationsSettingsTitle;

  /// Toggle label for due-date reminders.
  ///
  /// In en, this message translates to:
  /// **'Due-date reminders'**
  String get remindersLabel;

  /// Toggle label to mute all notifications for 30 days.
  ///
  /// In en, this message translates to:
  /// **'Mute all notifications'**
  String get muteNotificationsLabel;

  /// Round contributions title when the round number is unknown.
  ///
  /// In en, this message translates to:
  /// **'Round contributions'**
  String get contributionRoundTitleGeneric;

  /// Notification title: member joined.
  ///
  /// In en, this message translates to:
  /// **'New member joined'**
  String get notifMemberJoinedTitle;

  /// Notification body: member joined.
  ///
  /// In en, this message translates to:
  /// **'A new member joined “{gamiya}”.'**
  String notifMemberJoinedBody(String gamiya);

  /// Notification title: payment claimed.
  ///
  /// In en, this message translates to:
  /// **'Payment claimed'**
  String get notifPaymentClaimedTitle;

  /// Notification body: payment claimed.
  ///
  /// In en, this message translates to:
  /// **'A member marked their contribution as paid in “{gamiya}”.'**
  String notifPaymentClaimedBody(String gamiya);

  /// Notification title: payment confirmed.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmed'**
  String get notifPaymentConfirmedTitle;

  /// Notification body: payment confirmed.
  ///
  /// In en, this message translates to:
  /// **'Your contribution in “{gamiya}” was confirmed.'**
  String notifPaymentConfirmedBody(String gamiya);

  /// Notification title: payment rejected.
  ///
  /// In en, this message translates to:
  /// **'Payment rejected'**
  String get notifPaymentRejectedTitle;

  /// Notification body: payment rejected.
  ///
  /// In en, this message translates to:
  /// **'A payment claim in “{gamiya}” was rejected. Open the app for details.'**
  String notifPaymentRejectedBody(String gamiya);

  /// Notification title: round started.
  ///
  /// In en, this message translates to:
  /// **'A new round started'**
  String get notifRoundStartedTitle;

  /// Notification body: round started.
  ///
  /// In en, this message translates to:
  /// **'A new payout round started in “{gamiya}”.'**
  String notifRoundStartedBody(String gamiya);

  /// Notification title: you are the recipient.
  ///
  /// In en, this message translates to:
  /// **'It is your turn to receive'**
  String get notifRecipientYouTitle;

  /// Notification body: you are the recipient.
  ///
  /// In en, this message translates to:
  /// **'You are the recipient of the current round in “{gamiya}”.'**
  String notifRecipientYouBody(String gamiya);

  /// Notification title: due reminder.
  ///
  /// In en, this message translates to:
  /// **'Contribution reminder'**
  String get notifDueReminderTitle;

  /// Due reminder body: due in 2 days.
  ///
  /// In en, this message translates to:
  /// **'Your contribution in “{gamiya}” is due in 2 days.'**
  String notifDueReminderD2Body(String gamiya);

  /// Due reminder body: due tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Your contribution in “{gamiya}” is due tomorrow.'**
  String notifDueReminderD1Body(String gamiya);

  /// Due reminder body: due today.
  ///
  /// In en, this message translates to:
  /// **'Your contribution in “{gamiya}” is due today.'**
  String notifDueReminderD0Body(String gamiya);

  /// Notification title: overdue contribution.
  ///
  /// In en, this message translates to:
  /// **'Overdue contribution'**
  String get notifOverdueOrganizerTitle;

  /// Notification body: overdue contribution.
  ///
  /// In en, this message translates to:
  /// **'An overdue contribution is still unconfirmed in “{gamiya}”.'**
  String notifOverdueOrganizerBody(String gamiya);

  /// Title shown after registration when email confirmation is pending.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get registerEmailSentTitle;

  /// Body shown after registration when email confirmation is pending.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation link to {email}. Open it to activate your account, then sign in.'**
  String registerEmailSentBody(String email);

  /// Shown when an auth deep link is invalid or expired.
  ///
  /// In en, this message translates to:
  /// **'Link expired'**
  String get authLinkExpiredTitle;

  /// Body shown when an auth deep link is invalid or expired.
  ///
  /// In en, this message translates to:
  /// **'This activation link is invalid or expired. Sign in if your account is active, or create a new account.'**
  String get authLinkExpiredBody;

  /// Localized Gamiya app text: activityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// Localized Gamiya app text: activityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activity yet.'**
  String get activityEmpty;

  /// Localized Gamiya app text: activityLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load activity.'**
  String get activityLoadError;

  /// Localized Gamiya app text: statementTitle.
  ///
  /// In en, this message translates to:
  /// **'Statement'**
  String get statementTitle;

  /// Localized Gamiya app text: statementPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statementPaidLabel;

  /// Localized Gamiya app text: statementPendingLabel.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statementPendingLabel;

  /// Localized Gamiya app text: statementToReceiveLabel.
  ///
  /// In en, this message translates to:
  /// **'To receive'**
  String get statementToReceiveLabel;

  /// Localized Gamiya app text: statementNextDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get statementNextDueLabel;

  /// Localized Gamiya app text: statementShareAction.
  ///
  /// In en, this message translates to:
  /// **'Share summary'**
  String get statementShareAction;

  /// Localized Gamiya app text: statementSharePdfAction.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get statementSharePdfAction;

  /// Localized Gamiya app text: exportSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Export ledger'**
  String get exportSectionTitle;

  /// Localized Gamiya app text: exportCsvAction.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsvAction;

  /// Localized Gamiya app text: exportPdfAction.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdfAction;

  /// Localized Gamiya app text: activityGamiyaCreated.
  ///
  /// In en, this message translates to:
  /// **'Gamiya created'**
  String get activityGamiyaCreated;

  /// Localized Gamiya app text: activityGamiyaDraftUpdated.
  ///
  /// In en, this message translates to:
  /// **'Draft updated'**
  String get activityGamiyaDraftUpdated;

  /// Localized Gamiya app text: activityInviteCreated.
  ///
  /// In en, this message translates to:
  /// **'Invite created'**
  String get activityInviteCreated;

  /// Localized Gamiya app text: activityInviteRevoked.
  ///
  /// In en, this message translates to:
  /// **'Invite revoked'**
  String get activityInviteRevoked;

  /// Localized Gamiya app text: activityMemberJoined.
  ///
  /// In en, this message translates to:
  /// **'A member joined'**
  String get activityMemberJoined;

  /// Localized Gamiya app text: activityMemberLeft.
  ///
  /// In en, this message translates to:
  /// **'A member left'**
  String get activityMemberLeft;

  /// Localized Gamiya app text: activityMemberRemoved.
  ///
  /// In en, this message translates to:
  /// **'A member was removed'**
  String get activityMemberRemoved;

  /// Localized Gamiya app text: activityGamiyaCancelled.
  ///
  /// In en, this message translates to:
  /// **'Gamiya cancelled'**
  String get activityGamiyaCancelled;

  /// Localized Gamiya app text: activityPayoutOrderUpdated.
  ///
  /// In en, this message translates to:
  /// **'Payout order saved'**
  String get activityPayoutOrderUpdated;

  /// Localized Gamiya app text: activityRandomDrawGenerated.
  ///
  /// In en, this message translates to:
  /// **'Random draw generated'**
  String get activityRandomDrawGenerated;

  /// Localized Gamiya app text: activityGamiyaStarted.
  ///
  /// In en, this message translates to:
  /// **'Gamiya started'**
  String get activityGamiyaStarted;

  /// Localized Gamiya app text: activityContributionClaimed.
  ///
  /// In en, this message translates to:
  /// **'Payment claimed'**
  String get activityContributionClaimed;

  /// Localized Gamiya app text: activityContributionRejected.
  ///
  /// In en, this message translates to:
  /// **'Payment rejected'**
  String get activityContributionRejected;

  /// Localized Gamiya app text: activityContributionConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmed'**
  String get activityContributionConfirmed;

  /// Localized Gamiya app text: activityRoundCompleted.
  ///
  /// In en, this message translates to:
  /// **'Round completed'**
  String get activityRoundCompleted;

  /// Localized Gamiya app text: activityRoundActivated.
  ///
  /// In en, this message translates to:
  /// **'A new round started'**
  String get activityRoundActivated;

  /// Localized Gamiya app text: activityGamiyaCompleted.
  ///
  /// In en, this message translates to:
  /// **'Gamiya completed'**
  String get activityGamiyaCompleted;

  /// Localized Gamiya app text: updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// Localized Gamiya app text: updateAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is ready to download.'**
  String updateAvailableBody(String version);

  /// Localized Gamiya app text: updateNowAction.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateNowAction;

  /// Localized Gamiya app text: updateLaterAction.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLaterAction;

  /// Localized Gamiya app text: deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountTitle;

  /// Localized Gamiya app text: deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Your personal data will be anonymized and sign-in disabled. This cannot be undone.'**
  String get deleteAccountBody;

  /// Localized Gamiya app text: deleteAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccountAction;

  /// Localized Gamiya app text: deleteAccountBlocked.
  ///
  /// In en, this message translates to:
  /// **'You cannot delete your account while you still organize an unfinished gamiya. Complete or cancel it first.'**
  String get deleteAccountBlocked;

  /// Localized Gamiya app text: exportMyDataAction.
  ///
  /// In en, this message translates to:
  /// **'Export my data'**
  String get exportMyDataAction;

  /// Localized Gamiya app text: privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyTitle;

  /// Localized Gamiya app text: privacySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'How we use your data'**
  String get privacySummaryTitle;

  /// Localized Gamiya app text: privacySummaryBody.
  ///
  /// In en, this message translates to:
  /// **'We store your name, email, optional phone number, and contribution history to run your gamiyas and show statements to members. We never sell your data or use it for advertising. You can export or delete your data from your profile at any time.'**
  String get privacySummaryBody;

  /// Localized Gamiya app text: resetPasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get resetPasswordAction;

  /// Localized Gamiya app text: resetPasswordSentBody.
  ///
  /// In en, this message translates to:
  /// **'If the account exists, we sent a password reset link to your email.'**
  String get resetPasswordSentBody;

  /// Localized Gamiya app text: setPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get setPasswordTitle;

  /// Localized Gamiya app text: newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// Localized Gamiya app text: setPasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Update password'**
  String get setPasswordAction;

  /// Localized Gamiya app text: resetPasswordExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'This reset link is invalid or expired. Request a new one from the sign-in screen.'**
  String get resetPasswordExpiredBody;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
