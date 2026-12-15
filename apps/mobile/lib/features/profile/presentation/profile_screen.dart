import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:gamiya/features/auth/presentation/auth_controller.dart';
import 'package:gamiya/features/notifications/presentation/notification_providers.dart';
import 'package:gamiya/features/profile/domain/user_profile.dart';
import 'package:gamiya/features/profile/presentation/profile_controller.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

class ProfileScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        leading: IconButton(
          tooltip: l10n.homeTitle,
          onPressed: () => context.go(AppRoutes.home),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ProfileLoadError(
          error: error,
          onRetry: () => ref.invalidate(profileControllerProvider),
        ),
        data: (value) => _ProfileForm(key: ValueKey(value.id), profile: value),
      ),
    );
  }
}

class _ProfileLoadError extends ConsumerWidget {
  const new({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final errorValue = error;
    final message = errorValue is AppError
        ? errorValue.localizedMessage(l10n)
        : l10n.errorUnknown;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const new({super.key, required this.profile});

  final UserProfile profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.profile.displayName,
  );
  late final _phoneController = TextEditingController(
    text: widget.profile.phone ?? '',
  );
  late String _locale = widget.profile.locale;

  @override
  void didUpdateWidget(covariant _ProfileForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) {
      _nameController.text = widget.profile.displayName;
      _phoneController.text = widget.profile.phone ?? '';
      _locale = widget.profile.locale;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final themeState = ref.watch(themePreferenceProvider);
    final mode = themeState.value ?? ThemeMode.system;
    final mutationState = ref.watch(profileMutationProvider);
    final error = mutationState.error;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const Key('profile-display-name'),
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l10n.displayNameLabel,
                    ),
                    validator: (value) {
                      final name = value?.trim() ?? '';
                      if (name.isEmpty) {
                        return l10n.displayNameRequired;
                      }
                      if (name.length > 80) {
                        return l10n.displayNameTooLong;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('profile-phone'),
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: l10n.phoneLabel,
                      helperText: l10n.phoneOptional,
                    ),
                    validator: (value) => (value?.trim().length ?? 0) > 32
                        ? l10n.phoneTooLong
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: const Key('profile-language'),
                    initialValue: _locale,
                    decoration: InputDecoration(labelText: l10n.languageLabel),
                    items: [
                      DropdownMenuItem(
                        value: 'ar',
                        child: Text(l10n.languageArabic),
                      ),
                      DropdownMenuItem(
                        value: 'en',
                        child: Text(l10n.languageEnglish),
                      ),
                    ],
                    onChanged: mutationState.isSaving
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _locale = value);
                            }
                          },
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.themeLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ThemeMode>(
                    key: const Key('profile-theme'),
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(l10n.themeSystem),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(l10n.themeLight),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(l10n.themeDark),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (selection) => ref
                        .read(themePreferenceProvider.notifier)
                        .setMode(selection.first),
                  ),
                  const SizedBox(height: 24),
                  _NotificationSettings(locale: _locale),
                  const SizedBox(height: 24),
                  const _PrivacyAndDataSection(),
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      error.localizedMessage(l10n),
                      key: const Key('profile-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const Key('profile-save'),
                    onPressed: mutationState.isSaving ? null : _save,
                    child: mutationState.isSaving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.saveAction),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('profile-sign-out'),
                    onPressed: mutationState.isSaving
                        ? null
                        : () async {
                            await ref
                                .read(messagingCoordinatorProvider)
                                .handleSignOut();
                            if (!context.mounted) return;
                            await ref
                                .read(authControllerProvider.notifier)
                                .signOut();
                          },
                    child: Text(l10n.signOutAction),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    await ref
        .read(profileControllerProvider.notifier)
        .save(
          displayName: _nameController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          locale: _locale,
        );
  }
}

/// Notification permission and preference controls.
class _NotificationSettings extends ConsumerWidget {
  const new({required this.locale});

  final String locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final prefs = ref.watch(notificationPreferencesProvider);
    final coordinator = ref.watch(messagingCoordinatorProvider);
    final repository = ref.watch(notificationRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.notificationsSettingsTitle,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (coordinator.isAvailable)
          OutlinedButton.icon(
            key: const Key('notifications-enable'),
            onPressed: () =>
                coordinator.requestPermissionAndRegister(locale: locale),
            icon: const Icon(Icons.notifications_active_outlined),
            label: Text(l10n.notificationEnableAction),
          ),
        prefs.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton.icon(
            onPressed: () => ref.invalidate(notificationPreferencesProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.retry),
          ),
          data: (value) => Column(
            children: [
              SwitchListTile(
                key: const Key('notifications-reminders-toggle'),
                title: Text(l10n.remindersLabel),
                value: value.remindersEnabled,
                onChanged: (next) async {
                  await repository.setPreferences(
                    remindersEnabled: next,
                    // Normalize an expired mute to null; the RPC rejects
                    // past timestamps.
                    mutedUntil:
                        value.mutedUntil != null &&
                            value.mutedUntil!.isAfter(DateTime.now())
                        ? value.mutedUntil
                        : null,
                  );
                  ref.invalidate(notificationPreferencesProvider);
                },
              ),
              SwitchListTile(
                key: const Key('notifications-mute-toggle'),
                title: Text(l10n.muteNotificationsLabel),
                value: value.isMuted,
                onChanged: (next) async {
                  await repository.setPreferences(
                    remindersEnabled: value.remindersEnabled,
                    mutedUntil: next
                        ? DateTime.now().toUtc().add(const Duration(days: 30))
                        : null,
                  );
                  ref.invalidate(notificationPreferencesProvider);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Privacy link, personal-data export, and account deletion controls.
class _PrivacyAndDataSection extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.privacyTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('profile-privacy'),
          onPressed: () => context.push(AppRoutes.privacy),
          icon: const Icon(Icons.shield_outlined),
          label: Text(l10n.privacySummaryTitle),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('profile-export-data'),
          onPressed: () => _exportData(context, ref),
          icon: const Icon(Icons.file_download_outlined),
          label: Text(l10n.exportMyDataAction),
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          key: const Key('profile-delete-account'),
          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
          onPressed: () => _deleteAccount(context, ref),
          icon: const Icon(Icons.delete_forever_outlined),
          label: Text(l10n.deleteAccountTitle),
        ),
      ],
    );
  }

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    try {
      final data = await ref.read(profileRepositoryProvider).exportMyData();
      final bytes = utf8.encode(
        const JsonEncoder.withIndent('  ').convert(data),
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              name: 'gamiya-my-data.json',
              mimeType: 'application/json',
            ),
          ],
        ),
      );
    } on Object catch (error) {
      if (context.mounted) {
        _showError(context, error);
      }
    }
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteAccountTitle),
        content: Text(l10n.deleteAccountBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancelAction),
          ),
          FilledButton(
            key: const Key('delete-account-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteAccountAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      // Delete first: if the server blocks it (e.g. active gamiya), the
      // account stays signed in with push still registered.
      await ref.read(profileRepositoryProvider).deleteAccount();
      await ref.read(messagingCoordinatorProvider).handleSignOut();
      await ref.read(authControllerProvider.notifier).signOut();
    } on Object catch (error) {
      if (context.mounted) {
        _showError(context, error);
      }
    }
  }

  void _showError(BuildContext context, Object error) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error is AppError ? error.localizedMessage(l10n) : l10n.errorUnknown,
        ),
      ),
    );
  }
}
