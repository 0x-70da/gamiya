import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';

/// Localized, user-facing message for an [AppError].
///
/// Backend-specific [AppError.code]s will be mapped to dedicated messages as
/// each MVP introduces them; until then the category message is shown.
extension AppErrorLocalization on AppError {
  /// Returns the localized message for this error.
  String localizedMessage(AppLocalizations l10n) => switch (this) {
    NetworkError() => l10n.errorNetwork,
    AuthError() => l10n.errorAuth,
    ValidationError(code: 'PROFILE_DISPLAY_NAME_REQUIRED') =>
      l10n.profileDisplayNameRequiredError,
    ValidationError() => l10n.errorValidation,
    NotFoundError() => l10n.errorNotFound,
    ServerError() => l10n.errorServer,
    UnexpectedError() => l10n.errorUnknown,
  };
}
