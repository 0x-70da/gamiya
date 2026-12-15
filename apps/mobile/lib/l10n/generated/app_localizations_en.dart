// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'My Gamiya';

  @override
  String get appTagline => 'Transparent rotating savings groups';

  @override
  String get homeWelcomeTitle => 'Welcome to Gamiya';

  @override
  String get homeWelcomeBody =>
      'Track who paid, who is due and who receives the payout — without moving any money through the app.';

  @override
  String get backendStatusTitle => 'Backend connection';

  @override
  String get backendStatusLoading => 'Checking connection…';

  @override
  String get backendStatusConnected => 'Connected to the backend';

  @override
  String get backendStatusFailed => 'Could not reach the backend';

  @override
  String get retry => 'Try again';

  @override
  String get errorNetwork =>
      'No internet connection. Check your network and try again.';

  @override
  String get errorAuth => 'Your session is not valid. Please sign in again.';

  @override
  String get errorValidation => 'Some of the entered data is not valid.';

  @override
  String get errorNotFound => 'The requested item was not found.';

  @override
  String get errorServer =>
      'Something went wrong on our side. Please try again.';

  @override
  String get errorUnknown => 'Something unexpected happened. Please try again.';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get homeTitle => 'Home';

  @override
  String get myGamiyasTitle => 'My gamiyas';

  @override
  String get gamiyaEmptyTitle => 'Start a savings group';

  @override
  String get gamiyaEmptyBody => 'Create a gamiya and invite people to join.';

  @override
  String get createGamiyaAction => 'Create gamiya';

  @override
  String get joinGamiyaAction => 'Join with an invite code';

  @override
  String get createGamiyaTitle => 'New gamiya';

  @override
  String get wizardStepName => 'Name';

  @override
  String get wizardStepContribution => 'Contribution';

  @override
  String get wizardStepSchedule => 'Schedule and order';

  @override
  String get wizardStepReview => 'Review';

  @override
  String get gamiyaNameLabel => 'Gamiya name';

  @override
  String get gamiyaNameRequired => 'Enter a name between 1 and 80 characters.';

  @override
  String get gamiyaAmountLabel => 'Contribution in Egyptian pounds';

  @override
  String get gamiyaAmountInvalid =>
      'Enter an amount above zero with at most two decimals.';

  @override
  String get gamiyaFrequencyLabel => 'Contribution frequency';

  @override
  String get frequencyWeekly => 'Weekly';

  @override
  String get frequencyBiweekly => 'Every two weeks';

  @override
  String get frequencyMonthly => 'Monthly';

  @override
  String get gamiyaStartDateLabel => 'Start date';

  @override
  String get gamiyaPayoutOrderLabel => 'Payout order';

  @override
  String get payoutManual => 'Choose later';

  @override
  String get payoutRandom => 'Random draw later';

  @override
  String get maxMembersLabel => 'Maximum members (including organizer)';

  @override
  String get wizardNext => 'Next';

  @override
  String get wizardBack => 'Back';

  @override
  String get wizardCreate => 'Create gamiya';

  @override
  String get gamiyaDetailsTitle => 'Gamiya details';

  @override
  String get membersTitle => 'Members';

  @override
  String get organizerRole => 'Organizer';

  @override
  String get memberRole => 'Member';

  @override
  String get inviteAction => 'Create and share invite code';

  @override
  String get inviteCodeLabel => 'Invite code';

  @override
  String inviteCreatedMessage(String code) {
    return 'Invite code: $code';
  }

  @override
  String inviteShareMessage(String name, String code) {
    return 'Join “$name” on Gamiya. Use this invite code: $code';
  }

  @override
  String get joinGamiyaTitle => 'Join a gamiya';

  @override
  String get inviteCodeInputLabel => 'Invite code';

  @override
  String get joinGamiyaSubmit => 'Join';

  @override
  String get leaveGamiyaAction => 'Leave gamiya';

  @override
  String get removeMemberAction => 'Remove member';

  @override
  String get cancelGamiyaAction => 'Cancel gamiya';

  @override
  String get gamiyaCancelledMessage => 'Gamiya cancelled.';

  @override
  String get gamiyaJoinedMessage => 'You joined the gamiya.';

  @override
  String get gamiyaNotFoundMessage => 'The requested gamiya was not found.';

  @override
  String get gamiyaFullMessage => 'This gamiya has reached its member limit.';

  @override
  String get inviteInvalidMessage =>
      'This invite code is invalid, expired, or revoked.';

  @override
  String get gamiyaPermissionMessage =>
      'You do not have permission to do that.';

  @override
  String get gamiyaMutationError =>
      'The action could not be completed. Try again.';

  @override
  String get gamiyaStatusDraft => 'Draft';

  @override
  String get gamiyaStatusCancelled => 'Cancelled';

  @override
  String get gamiyaStatusActive => 'Active';

  @override
  String get gamiyaStatusCompleted => 'Completed';

  @override
  String get gamiyaLoadError => 'Could not load gamiyas.';

  @override
  String get gamiyaContribution => 'Contribution';

  @override
  String gamiyaMembersCount(int count) {
    return '$count members';
  }

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginHeading => 'Welcome back';

  @override
  String get registerTitle => 'Create account';

  @override
  String get registerHeading => 'Join Gamiya';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailRequired => 'Enter your email address.';

  @override
  String get emailInvalid => 'Enter a valid email address.';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordRequired => 'Enter your password.';

  @override
  String get passwordTooShort => 'Use at least 8 characters.';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match.';

  @override
  String get displayNameLabel => 'Display name';

  @override
  String get displayNameRequired => 'Enter your name.';

  @override
  String get displayNameTooLong => 'Use 80 characters or fewer.';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get phoneOptional => 'Optional';

  @override
  String get phoneTooLong => 'Use 32 characters or fewer.';

  @override
  String get loginAction => 'Sign in';

  @override
  String get registerAction => 'Create account';

  @override
  String get createAccountAction => 'Create a new account';

  @override
  String get haveAccountAction => 'Already have an account? Sign in';

  @override
  String get profileTitle => 'Your profile';

  @override
  String get profileAction => 'Profile';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get themeLabel => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get saveAction => 'Save changes';

  @override
  String get signOutAction => 'Sign out';

  @override
  String get profileDisplayNameRequiredError =>
      'Enter your name to create an account.';

  @override
  String get inviteCodeHint => 'Example: AB12CD34';

  @override
  String get memberUnknownName => 'Member';

  @override
  String get gamiyaCancelConfirm => 'Do you want to cancel this gamiya?';

  @override
  String get gamiyaLeaveConfirm => 'Do you want to leave this gamiya?';

  @override
  String get confirmAction => 'Confirm';

  @override
  String get scheduleTitle => 'Payout schedule';

  @override
  String get payoutOrderInstruction =>
      'Drag members to choose who receives the pot first.';

  @override
  String get payoutOrderSave => 'Save payout order';

  @override
  String get payoutOrderSaved => 'Payout order saved.';

  @override
  String get startGamiyaAction => 'Start gamiya';

  @override
  String get startGamiyaConfirmTitle => 'Start this gamiya?';

  @override
  String get startGamiyaConfirmBody =>
      'Starting creates the full payout schedule and locks the member list. You cannot change the order or members afterward.';

  @override
  String get scheduleDrawTitle => 'Random draw result';

  @override
  String get scheduleManualTitle => 'Saved payout order';

  @override
  String scheduleRoundLabel(int round) {
    return 'Round $round';
  }

  @override
  String get scheduleRecipientLabel => 'Recipient';

  @override
  String get scheduleDueDateLabel => 'Due date';

  @override
  String get scheduleStatusActive => 'Current round';

  @override
  String get scheduleStatusUpcoming => 'Upcoming';

  @override
  String get scheduleStatusCompleted => 'Completed';

  @override
  String get scheduleOpenAction => 'View schedule';

  @override
  String get scheduleEmpty => 'The schedule is not available yet.';

  @override
  String get scheduleLoadError => 'Could not load the payout schedule.';

  @override
  String get payoutOrderRequiredError =>
      'Save the complete member order before starting.';

  @override
  String get minimumMembersRequiredError =>
      'At least three members are required to start.';

  @override
  String get payoutRandomWillReveal =>
      'A secure random draw will determine the order when you start.';

  @override
  String get payoutOrderWaitingOrganizer =>
      'The organizer will choose the payout order before starting.';

  @override
  String contributionRoundTitle(int round) {
    return 'Round $round Contributions';
  }

  @override
  String get contributionLoadError => 'Could not load contributions.';

  @override
  String get contributionEmpty => 'No contributions in this round yet.';

  @override
  String get contributionProgress => 'Progress';

  @override
  String get contributionStatusPending => 'Pending';

  @override
  String get contributionStatusClaimed => 'Claimed';

  @override
  String get contributionStatusConfirmed => 'Confirmed';

  @override
  String get contributionStatusRejected => 'Rejected';

  @override
  String get contributionRejectReason => 'Rejection reason';

  @override
  String get contributionOverdue => 'Overdue';

  @override
  String get contributionClaimAction => 'I paid';

  @override
  String get contributionConfirmAction => 'Confirm receipt';

  @override
  String get contributionRejectAction => 'Reject';

  @override
  String get contributionRejectTitle => 'Reject contribution';

  @override
  String get contributionActionError =>
      'The action could not be completed. Try again.';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get myDuesTitle => 'My dues';

  @override
  String get myDuesEmpty => 'No outstanding dues.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications yet.';

  @override
  String get notificationsLoadError => 'Could not load notifications.';

  @override
  String get notificationEnableAction => 'Enable notifications';

  @override
  String get notificationsSettingsTitle => 'Notifications & reminders';

  @override
  String get remindersLabel => 'Due-date reminders';

  @override
  String get muteNotificationsLabel => 'Mute all notifications';

  @override
  String get contributionRoundTitleGeneric => 'Round contributions';

  @override
  String get notifMemberJoinedTitle => 'New member joined';

  @override
  String notifMemberJoinedBody(String gamiya) {
    return 'A new member joined “$gamiya”.';
  }

  @override
  String get notifPaymentClaimedTitle => 'Payment claimed';

  @override
  String notifPaymentClaimedBody(String gamiya) {
    return 'A member marked their contribution as paid in “$gamiya”.';
  }

  @override
  String get notifPaymentConfirmedTitle => 'Payment confirmed';

  @override
  String notifPaymentConfirmedBody(String gamiya) {
    return 'Your contribution in “$gamiya” was confirmed.';
  }

  @override
  String get notifPaymentRejectedTitle => 'Payment rejected';

  @override
  String notifPaymentRejectedBody(String gamiya) {
    return 'A payment claim in “$gamiya” was rejected. Open the app for details.';
  }

  @override
  String get notifRoundStartedTitle => 'A new round started';

  @override
  String notifRoundStartedBody(String gamiya) {
    return 'A new payout round started in “$gamiya”.';
  }

  @override
  String get notifRecipientYouTitle => 'It is your turn to receive';

  @override
  String notifRecipientYouBody(String gamiya) {
    return 'You are the recipient of the current round in “$gamiya”.';
  }

  @override
  String get notifDueReminderTitle => 'Contribution reminder';

  @override
  String notifDueReminderD2Body(String gamiya) {
    return 'Your contribution in “$gamiya” is due in 2 days.';
  }

  @override
  String notifDueReminderD1Body(String gamiya) {
    return 'Your contribution in “$gamiya” is due tomorrow.';
  }

  @override
  String notifDueReminderD0Body(String gamiya) {
    return 'Your contribution in “$gamiya” is due today.';
  }

  @override
  String get notifOverdueOrganizerTitle => 'Overdue contribution';

  @override
  String notifOverdueOrganizerBody(String gamiya) {
    return 'An overdue contribution is still unconfirmed in “$gamiya”.';
  }

  @override
  String get registerEmailSentTitle => 'Check your email';

  @override
  String registerEmailSentBody(String email) {
    return 'We sent a confirmation link to $email. Open it to activate your account, then sign in.';
  }

  @override
  String get authLinkExpiredTitle => 'Link expired';

  @override
  String get authLinkExpiredBody =>
      'This activation link is invalid or expired. Sign in if your account is active, or create a new account.';

  @override
  String get activityTitle => 'Activity';

  @override
  String get activityEmpty => 'No activity yet.';

  @override
  String get activityLoadError => 'Could not load activity.';

  @override
  String get statementTitle => 'Statement';

  @override
  String get statementPaidLabel => 'Paid';

  @override
  String get statementPendingLabel => 'Pending';

  @override
  String get statementToReceiveLabel => 'To receive';

  @override
  String get statementNextDueLabel => 'Next due';

  @override
  String get statementShareAction => 'Share summary';

  @override
  String get statementSharePdfAction => 'Share PDF';

  @override
  String get exportSectionTitle => 'Export ledger';

  @override
  String get exportCsvAction => 'Export CSV';

  @override
  String get exportPdfAction => 'Export PDF';

  @override
  String get activityGamiyaCreated => 'Gamiya created';

  @override
  String get activityGamiyaDraftUpdated => 'Draft updated';

  @override
  String get activityInviteCreated => 'Invite created';

  @override
  String get activityInviteRevoked => 'Invite revoked';

  @override
  String get activityMemberJoined => 'A member joined';

  @override
  String get activityMemberLeft => 'A member left';

  @override
  String get activityMemberRemoved => 'A member was removed';

  @override
  String get activityGamiyaCancelled => 'Gamiya cancelled';

  @override
  String get activityPayoutOrderUpdated => 'Payout order saved';

  @override
  String get activityRandomDrawGenerated => 'Random draw generated';

  @override
  String get activityGamiyaStarted => 'Gamiya started';

  @override
  String get activityContributionClaimed => 'Payment claimed';

  @override
  String get activityContributionRejected => 'Payment rejected';

  @override
  String get activityContributionConfirmed => 'Payment confirmed';

  @override
  String get activityRoundCompleted => 'Round completed';

  @override
  String get activityRoundActivated => 'A new round started';

  @override
  String get activityGamiyaCompleted => 'Gamiya completed';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateAvailableBody(String version) {
    return 'Version $version is ready to download.';
  }

  @override
  String get updateNowAction => 'Update now';

  @override
  String get updateLaterAction => 'Later';

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountBody =>
      'Your personal data will be anonymized and sign-in disabled. This cannot be undone.';

  @override
  String get deleteAccountAction => 'Delete my account';

  @override
  String get deleteAccountBlocked =>
      'You cannot delete your account while you still organize an unfinished gamiya. Complete or cancel it first.';

  @override
  String get exportMyDataAction => 'Export my data';

  @override
  String get privacyTitle => 'Privacy';

  @override
  String get privacySummaryTitle => 'How we use your data';

  @override
  String get privacySummaryBody =>
      'We store your name, email, optional phone number, and contribution history to run your gamiyas and show statements to members. We never sell your data or use it for advertising. You can export or delete your data from your profile at any time.';

  @override
  String get resetPasswordAction => 'Forgot password?';

  @override
  String get resetPasswordSentBody =>
      'If the account exists, we sent a password reset link to your email.';

  @override
  String get setPasswordTitle => 'Set a new password';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get setPasswordAction => 'Update password';

  @override
  String get resetPasswordExpiredBody =>
      'This reset link is invalid or expired. Request a new one from the sign-in screen.';
}
