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
  /// **'Gamiya'**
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
