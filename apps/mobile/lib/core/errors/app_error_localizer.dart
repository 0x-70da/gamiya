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
    ValidationError(
      code: 'NOT_AUTHENTICATED' ||
          'NOT_ORGANIZER' ||
          'NOT_MEMBER' ||
          'NOT_CONTRIBUTION_OWNER' ||
          'NOT_PAYMENT_CONFIRMER',
    ) =>
      l10n.gamiyaPermissionMessage,
    ValidationError(
      code: 'GAMIYA_NOT_FOUND' ||
          'INVITE_NOT_FOUND' ||
          'CONTRIBUTION_NOT_FOUND',
    ) =>
      l10n.gamiyaNotFoundMessage,
    ValidationError(
      code: 'CONTRIBUTION_NOT_PENDING' ||
          'CONTRIBUTION_NOT_CLAIMED' ||
          'CONTRIBUTION_ROUND_NOT_ACTIVE' ||
          'INVALID_REJECTION_REASON' ||
          'INVALID_LIMIT' ||
          'INVALID_CURSOR',
    ) =>
      l10n.contributionActionError,
    ValidationError(code: 'ACCOUNT_HAS_ACTIVE_GAMIYA') =>
      l10n.deleteAccountBlocked,
    ValidationError(code: 'GAMIYA_FULL') => l10n.gamiyaFullMessage,
    ValidationError(code: 'MINIMUM_MEMBERS_REQUIRED') =>
      l10n.minimumMembersRequiredError,
    ValidationError(code: 'PAYOUT_ORDER_REQUIRED') =>
      l10n.payoutOrderRequiredError,
    ValidationError(
      code: 'GAMIYA_NOT_DRAFT' ||
          'INVALID_PAYOUT_ORDER' ||
          'INVALID_PAYOUT_ORDER_MODE',
    ) =>
      l10n.gamiyaMutationError,
    ValidationError(code: 'INVALID_INVITE' || 'INVALID_INVITE_EXPIRY') =>
      l10n.inviteInvalidMessage,
    ValidationError(
      code: 'ALREADY_MEMBER' ||
          'MEMBER_NOT_FOUND' ||
          'CANNOT_REMOVE_ORGANIZER' ||
          'ORGANIZER_CANNOT_LEAVE',
    ) =>
      l10n.gamiyaMutationError,
    ValidationError(code: 'PROFILE_DISPLAY_NAME_REQUIRED') =>
      l10n.profileDisplayNameRequiredError,
    ValidationError() => l10n.errorValidation,
    NotFoundError() => l10n.errorNotFound,
    ServerError() => l10n.errorServer,
    UnexpectedError() => l10n.errorUnknown,
  };
}
