import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  bool _awaitingConfirmation = false;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authControllerProvider);
    final error = authState.asError?.error;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.registerTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: _awaitingConfirmation
                  ? _CheckEmailPanel(
                      key: const Key('register-check-email'),
                      email: _emailController.text.trim(),
                      onSignIn: () => context.go(AppRoutes.login),
                    )
                  : Form(
                      key: _formKey,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.registerHeading,
                              style: Theme.of(context).textTheme.headlineSmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            TextFormField(
                              key: const Key('register-name'),
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              decoration: InputDecoration(
                                labelText: l10n.displayNameLabel,
                              ),
                              validator: (value) => _validateName(value, l10n),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const Key('register-email'),
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: l10n.emailLabel,
                              ),
                              validator: (value) => _validateEmail(value, l10n),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const Key('register-password'),
                              controller: _passwordController,
                              obscureText: true,
                              autofillHints: const [AutofillHints.newPassword],
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: l10n.passwordLabel,
                              ),
                              validator: (value) =>
                                  _validatePassword(value, l10n),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const Key('register-confirm-password'),
                              controller: _confirmationController,
                              obscureText: true,
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: l10n.confirmPasswordLabel,
                              ),
                              validator: (value) =>
                                  value != _passwordController.text
                                  ? l10n.passwordsDoNotMatch
                                  : null,
                              onFieldSubmitted: (_) => _submit(),
                            ),
                            if (error != null) ...[
                              const SizedBox(height: 16),
                              _AuthErrorMessage(error: error),
                            ],
                            const SizedBox(height: 24),
                            FilledButton(
                              key: const Key('register-submit'),
                              onPressed: authState.isLoading ? null : _submit,
                              child: authState.isLoading
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(l10n.registerAction),
                            ),
                            TextButton(
                              onPressed: () => context.go(AppRoutes.login),
                              child: Text(l10n.haveAccountAction),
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
        .signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          displayName: _nameController.text.trim(),
        );
    if (!mounted) return;
    // With email confirmation enabled there is no session yet: tell the user
    // to check their inbox instead of silently returning to the form.
    if (ref.read(authRepositoryProvider).currentUser == null &&
        ref.read(authControllerProvider) is AsyncData) {
      setState(() => _awaitingConfirmation = true);
    }
  }
}

/// Shown after registration when the account still needs email confirmation.
class _CheckEmailPanel extends StatelessWidget {
  const new({super.key, required this.email, required this.onSignIn});

  final String email;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.mark_email_unread_outlined,
          size: 56,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          l10n.registerEmailSentTitle,
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(l10n.registerEmailSentBody(email), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(onPressed: onSignIn, child: Text(l10n.loginAction)),
      ],
    );
  }
}

String? _validateName(String? value, AppLocalizations l10n) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) {
    return l10n.displayNameRequired;
  }
  if (name.length > 80) {
    return l10n.displayNameTooLong;
  }
  return null;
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

String? _validatePassword(String? value, AppLocalizations l10n) {
  if (value == null || value.isEmpty) {
    return l10n.passwordRequired;
  }
  if (value.length < 8) {
    return l10n.passwordTooShort;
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
