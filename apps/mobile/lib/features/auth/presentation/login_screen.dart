import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const new({super.key, this.showLinkExpired = false});

  /// Shows the expired-confirmation-link notice (set via deep-link failure).
  final bool showLinkExpired;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authControllerProvider);
    final error = authState.asError?.error;
    final isLoading = authState.isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.loginTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.loginHeading,
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        key: const Key('login-email'),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(labelText: l10n.emailLabel),
                        validator: (value) => _validateEmail(value, l10n),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('login-password'),
                        controller: _passwordController,
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: l10n.passwordLabel,
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? l10n.passwordRequired
                            : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (widget.showLinkExpired) ...[
                        const SizedBox(height: 16),
                        const _LinkExpiredNotice(),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 16),
                        _AuthErrorMessage(error: error),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key('login-submit'),
                        onPressed: isLoading ? null : _submit,
                        child: isLoading
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(l10n.loginAction),
                      ),
                      TextButton(
                        onPressed: () => context.go(AppRoutes.register),
                        child: Text(l10n.createAccountAction),
                      ),
                      TextButton(
                        key: const Key('login-forgot-password'),
                        onPressed: authState.isLoading ? null : _resetPassword,
                        child: Text(l10n.resetPasswordAction),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    await ref
        .read(authControllerProvider.notifier)
        .signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
  }

  Future<void> _resetPassword() async {
    final l10n = AppLocalizations.of(context);
    final email = await showDialog<String>(
      context: context,
      builder: (_) =>
          _ResetEmailDialog(initialEmail: _emailController.text.trim()),
    );
    if (email == null || email.isEmpty || !mounted) return;
    try {
      await ref.read(authRepositoryProvider).resetPassword(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.resetPasswordSentBody)));
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is AppError
                ? error.localizedMessage(l10n)
                : l10n.errorUnknown,
          ),
        ),
      );
    }
  }
}

/// Email prompt for password reset. Owns its controller so disposal waits
/// until the dialog route (and its exit animation) is gone.
class _ResetEmailDialog extends StatefulWidget {
  const new({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ResetEmailDialog> createState() => _ResetEmailDialogState();
}

class _ResetEmailDialogState extends State<_ResetEmailDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialEmail,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.resetPasswordAction),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.emailAddress,
        decoration: InputDecoration(labelText: l10n.emailLabel),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelAction),
        ),
        FilledButton(
          key: const Key('reset-password-confirm'),
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(l10n.resetPasswordAction),
        ),
      ],
    );
  }
}

String? _validateEmail(String? value, AppLocalizations l10n) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) {
    return l10n.emailRequired;
  }
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return l10n.emailInvalid;
  }
  return null;
}

class _AuthErrorMessage extends StatelessWidget {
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
      key: const Key('auth-error'),
      style: TextStyle(color: Theme.of(context).colorScheme.error),
      textAlign: TextAlign.center,
    );
  }
}

/// Shown when an email-confirmation deep link could not be exchanged.
class _LinkExpiredNotice extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(Icons.link_off, color: theme.colorScheme.error),
        const SizedBox(height: 8),
        Text(
          l10n.authLinkExpiredTitle,
          key: const Key('auth-link-expired'),
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.error,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(l10n.authLinkExpiredBody, textAlign: TextAlign.center),
      ],
    );
  }
}
