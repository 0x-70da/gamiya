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
}
