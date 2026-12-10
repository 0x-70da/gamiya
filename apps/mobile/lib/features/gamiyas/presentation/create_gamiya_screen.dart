import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gamiya/core/errors/app_error_localizer.dart';
import 'package:gamiya/core/errors/app_error_mapper.dart';
import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/features/gamiyas/domain/gamiya.dart';
import 'package:gamiya/features/gamiyas/domain/money.dart';
import 'package:gamiya/features/gamiyas/presentation/gamiya_providers.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Four-step draft creation flow.
class CreateGamiyaScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<CreateGamiyaScreen> createState() => _CreateGamiyaScreenState();
}

class _CreateGamiyaScreenState extends ConsumerState<CreateGamiyaScreen> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  int _step = 0;
  String _frequency = 'monthly';
  String _payoutOrderMode = 'manual';
  DateTime _startDate = DateTime.now().add(const Duration(days: 7));
  int _maxMembers = 3;
  String? _validationMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isSubmitting = ref.watch(gamiyaActionsProvider);
    final steps = [
      l10n.wizardStepName,
      l10n.wizardStepContribution,
      l10n.wizardStepSchedule,
      l10n.wizardStepReview,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.createGamiyaTitle),
        leading: IconButton(
          tooltip: l10n.wizardBack,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 12),
              child: Row(
                children: [
                  for (var index = 0; index < steps.length; index++) ...[
                    Expanded(
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: index <= _step
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                            foregroundColor: index <= _step
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                            child: Text('${index + 1}'),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            steps[index],
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                key: Key('create-step-$_step'),
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 20),
                children: [_buildStep(context, l10n)],
              ),
            ),
            if (_validationMessage case final message?)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
                child: Text(
                  message,
                  key: const Key('create-validation-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('create-back'),
                        onPressed: isSubmitting ? null : _back,
                        child: Text(l10n.wizardBack),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: Key(_step == 3 ? 'create-submit' : 'create-next'),
                      onPressed: isSubmitting
                          ? null
                          : _step == 3
                          ? () => _submit(l10n)
                          : () => _next(l10n),
                      child: isSubmitting
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _step == 3 ? l10n.wizardCreate : l10n.wizardNext,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(
    BuildContext context,
    AppLocalizations l10n,
  ) => switch (_step) {
    0 => TextFormField(
      key: const Key('create-name'),
      controller: _nameController,
      maxLength: 80,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: l10n.gamiyaNameLabel),
    ),
    1 => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const Key('create-amount'),
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.gamiyaAmountLabel,
            prefixIcon: const Icon(Icons.payments_outlined),
          ),
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          key: const Key('create-frequency'),
          initialValue: _frequency,
          decoration: InputDecoration(labelText: l10n.gamiyaFrequencyLabel),
          items: [
            DropdownMenuItem(
              value: 'weekly',
              child: Text(l10n.frequencyWeekly),
            ),
            DropdownMenuItem(
              value: 'biweekly',
              child: Text(l10n.frequencyBiweekly),
            ),
            DropdownMenuItem(
              value: 'monthly',
              child: Text(l10n.frequencyMonthly),
            ),
          ],
          onChanged: (value) => setState(() => _frequency = value ?? 'monthly'),
        ),
      ],
    ),
    2 => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          key: const Key('create-start-date'),
          onPressed: () => _selectDate(context),
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            '${l10n.gamiyaStartDateLabel}: '
            '${MaterialLocalizations.of(context).formatMediumDate(_startDate)}',
          ),
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          key: const Key('create-order-mode'),
          initialValue: _payoutOrderMode,
          decoration: InputDecoration(labelText: l10n.gamiyaPayoutOrderLabel),
          items: [
            DropdownMenuItem(value: 'manual', child: Text(l10n.payoutManual)),
            DropdownMenuItem(value: 'random', child: Text(l10n.payoutRandom)),
          ],
          onChanged: (value) =>
              setState(() => _payoutOrderMode = value ?? 'manual'),
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<int>(
          key: const Key('create-max-members'),
          initialValue: _maxMembers,
          decoration: InputDecoration(labelText: l10n.maxMembersLabel),
          items: [
            for (var count = 3; count <= 30; count++)
              DropdownMenuItem(value: count, child: Text('$count')),
          ],
          onChanged: (value) => setState(() => _maxMembers = value ?? 3),
        ),
      ],
    ),
    _ => _ReviewSummary(
      name: _nameController.text.trim(),
      amount: parsePiasters(_amountController.text) ?? 0,
      frequency: _frequency,
      startDate: _startDate,
      maxMembers: _maxMembers,
    ),
  };

  void _next(AppLocalizations l10n) {
    setState(() {
      _validationMessage = null;
      if (_step == 0) {
        final name = _nameController.text.trim();
        if (name.isEmpty || name.length > 80) {
          _validationMessage = l10n.gamiyaNameRequired;
          return;
        }
      }
      if (_step == 1 && parsePiasters(_amountController.text) == null) {
        _validationMessage = l10n.gamiyaAmountInvalid;
        return;
      }
      _step++;
    });
  }

  void _back() => setState(() {
    _validationMessage = null;
    _step--;
  });

  Future<void> _selectDate(BuildContext context) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected != null && mounted) setState(() => _startDate = selected);
  }

  Future<void> _submit(AppLocalizations l10n) async {
    setState(() => _validationMessage = null);
    final amount = parsePiasters(_amountController.text);
    if (amount == null) {
      setState(() {
        _step = 1;
        _validationMessage = l10n.gamiyaAmountInvalid;
      });
      return;
    }
    try {
      final id = await ref
          .read(gamiyaActionsProvider.notifier)
          .createGamiya(
            GamiyaDraftInput(
              name: _nameController.text.trim(),
              contributionAmount: amount,
              frequency: _frequency,
              startDate: _startDate,
              payoutOrderMode: _payoutOrderMode,
              maxMembers: _maxMembers,
            ),
          );
      if (mounted) context.go(AppRoutes.gamiyaDetailPath(id));
    } on Object catch (error) {
      if (!mounted) return;
      final appError = mapException(error);
      setState(() => _validationMessage = appError.localizedMessage(l10n));
    }
  }
}

class _ReviewSummary extends StatelessWidget {
  const new({
    required this.name,
    required this.amount,
    required this.frequency,
    required this.startDate,
    required this.maxMembers,
  });

  final String name;
  final int amount;
  final String frequency;
  final DateTime startDate;
  final int maxMembers;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final startDateLabel = MaterialLocalizations.of(context)
        .formatMediumDate(startDate);
    final frequencyLabel = switch (frequency) {
      'weekly' => l10n.frequencyWeekly,
      'biweekly' => l10n.frequencyBiweekly,
      _ => l10n.frequencyMonthly,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Text(
              '${l10n.gamiyaContribution}: '
              '${formatPiasters(amount, l10n.localeName)}',
            ),
            const SizedBox(height: 8),
            Text('${l10n.gamiyaFrequencyLabel}: $frequencyLabel'),
            const SizedBox(height: 8),
            Text(
              '${l10n.gamiyaStartDateLabel}: '
              '$startDateLabel',
            ),
            const SizedBox(height: 8),
            Text('${l10n.maxMembersLabel}: $maxMembers'),
          ],
        ),
      ),
    );
  }
}
