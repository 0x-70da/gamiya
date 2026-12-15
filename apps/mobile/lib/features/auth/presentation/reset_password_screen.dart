import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the user set a new password after a password-recovery deep link
/// established a session. Without a session the reset link has expired.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const new({super.key, this.onPasswordUpdated});

  /// Called after a successful update (tests); defaults to going home.
  final VoidCallback? onPasswordUpdated;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _submitting = false;
  Object? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Watch auth state so arriving recovery sessions rebuild this screen;
    // read the repository for the live user (error states keep the user).
    final authState = ref.watch(authControllerProvider);
    final signedIn = ref.read(authRepositoryProvider).currentUser != null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.setPasswordTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: signedIn
                  ? _buildForm(l10n)
                  : authState.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildExpired(l10n),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpired(AppLocalizations l10n) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.link_off, color: theme.colorScheme.error),
        const SizedBox(height: 16),
        Text(
          l10n.authLinkExpiredTitle,
          key: const Key('reset-link-expired'),
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(l10n.resetPasswordExpiredBody, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => context.go(AppRoutes.login),
          child: Text(l10n.loginAction),
        ),
      ],
    );
  }

  Widget _buildForm(AppLocalizations l10n) {
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('reset-new-password'),
              controller: _passwordController,
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: l10n.newPasswordLabel),
              validator: (value) => value == null || value.isEmpty
                  ? l10n.passwordRequired
                  : value.length < 8
                  ? l10n.passwordTooShort
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('reset-confirm-password'),
              controller: _confirmController,
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: l10n.confirmPasswordLabel),
              validator: (value) => value != _passwordController.text
                  ? l10n.passwordsDoNotMatch
                  : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              _ErrorMessage(error: _error!),
            ],
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('reset-password-submit'),
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.setPasswordAction),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updatePassword(_passwordController.text);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = error;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    if (widget.onPasswordUpdated != null) {
      widget.onPasswordUpdated!();
    } else {
      context.go(AppRoutes.home);
    }
  }
}

class _ErrorMessage extends StatelessWidget {
  const new({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final message = error is AppError
        ? (error as AppError).localizedMessage(l10n)
        : l10n.errorUnknown;
    return Text(
      message,
      key: const Key('reset-password-error'),
      style: TextStyle(color: Theme.of(context).colorScheme.error),
      textAlign: TextAlign.center,
    );
  }
}
