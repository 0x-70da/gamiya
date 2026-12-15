import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Lets a signed-in user join with a manually entered invite code.
class JoinGamiyaScreen extends ConsumerStatefulWidget {
  const new({super.key, this.initialCode});

  /// Prefilled invite code (from an invite deep link), if any.
  final String? initialCode;

  @override
  ConsumerState<JoinGamiyaScreen> createState() => _JoinGamiyaScreenState();
}

class _JoinGamiyaScreenState extends ConsumerState<JoinGamiyaScreen> {
  late final _codeController = TextEditingController(
    text: widget.initialCode ?? '',
  );
  String? _errorMessage;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isJoining = ref.watch(gamiyaActionsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.joinGamiyaTitle),
        leading: IconButton(
          tooltip: l10n.homeTitle,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('join-code'),
                    controller: _codeController,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    maxLength: 8,
                    inputFormatters: [
                      TextInputFormatter.withFunction((oldValue, newValue) {
                        final code = newValue.text
                            .replaceAll(RegExp(r'\s+'), '')
                            .toUpperCase();
                        return TextEditingValue(
                          text: code,
                          selection: TextSelection.collapsed(
                            offset: code.length,
                          ),
                        );
                      }),
                    ],
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                    decoration: InputDecoration(
                      labelText: l10n.inviteCodeInputLabel,
                      hintText: l10n.inviteCodeHint,
                    ),
                  ),
                  if (_errorMessage case final message?) ...[
                    const SizedBox(height: 8),
                    Text(
                      message,
                      key: const Key('join-error'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('join-submit'),
                    onPressed: isJoining ? null : () => _join(l10n),
                    child: isJoining
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.joinGamiyaSubmit),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _join(AppLocalizations l10n) async {
    setState(() => _errorMessage = null);
    try {
      final id = await ref
          .read(gamiyaActionsProvider.notifier)
          .joinGamiya(_codeController.text);
      if (mounted) context.go(AppRoutes.gamiyaDetailPath(id));
    } on Object catch (error) {
      if (!mounted) return;
      final appError = mapException(error);
      setState(() => _errorMessage = appError.localizedMessage(l10n));
    }
  }
}
