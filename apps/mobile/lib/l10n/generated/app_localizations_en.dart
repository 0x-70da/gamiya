// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Gamiya';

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
}
