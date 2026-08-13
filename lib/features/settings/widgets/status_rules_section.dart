import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/semantic_colors.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/repositories/status_rules_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../settings_providers.dart';

/// Settings section: the "expiring" threshold, in days.
///
/// Reads live from `StatusRulesRepository.watchAll()` — the same stream
/// `ExpiryStatusService`'s callers observe (see ADR-02) — so this widget
/// always shows the value actually driving classification, and a change made
/// here re-classifies the whole inventory immediately, without a restart.
///
/// Status colors ([SemanticColors]) are fixed per-theme and not stored in
/// `status_rules`, so they are shown here for context but are not editable;
/// see the T10 report for why per-rule custom colors are out of scope.
class StatusRulesSection extends ConsumerStatefulWidget {
  const StatusRulesSection({super.key});

  @override
  ConsumerState<StatusRulesSection> createState() => _StatusRulesSectionState();
}

class _StatusRulesSectionState extends ConsumerState<StatusRulesSection> {
  final _formKey = GlobalKey<FormState>();
  final _thresholdController = TextEditingController();
  String? _lastSyncedValue;

  @override
  void dispose() {
    _thresholdController.dispose();
    super.dispose();
  }

  Color _colorFor(BuildContext context, String statusKey) {
    final colors =
        Theme.of(context).extension<SemanticColors>() ?? SemanticColors.light;
    return switch (statusKey) {
      'fresh' => colors.statusFresh,
      'expiring' => colors.statusExpiring,
      'expired' => colors.statusExpired,
      _ => colors.statusFresh,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final repositoryAsync = ref.watch(statusRulesRepositoryProvider);
    final rulesAsync = ref.watch(watchStatusRulesProvider);

    return repositoryAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) =>
          Padding(padding: const EdgeInsets.all(16), child: Text('$error')),
      data: (repository) {
        final rules = rulesAsync.value ?? const <StatusRule>[];
        StatusRule? expiringRule;
        for (final rule in rules) {
          if (rule.statusKey == ProductStatus.expiring.key) {
            expiringRule = rule;
          }
        }

        if (expiringRule != null) {
          final currentValue = expiringRule.thresholdDays.toString();
          if (_lastSyncedValue != currentValue) {
            _lastSyncedValue = currentValue;
            _thresholdController.text = currentValue;
          }
        }

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.settingsSectionStatusRules,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final rule in rules)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 6,
                            backgroundColor: _colorFor(context, rule.statusKey),
                          ),
                          const SizedBox(width: 4),
                          Text(rule.name),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Form(
                key: _formKey,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('settings_expiring_threshold'),
                        controller: _thresholdController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.settingsExpiringThresholdLabel,
                          helperText: l10n.settingsExpiringThresholdHint,
                          helperMaxLines: 3,
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value ?? '');
                          return (parsed == null || parsed < 0)
                              ? l10n.settingsExpiringThresholdInvalid
                              : null;
                        },
                        onFieldSubmitted: (_) =>
                            _submit(repository, expiringRule),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.check),
                      tooltip: l10n.actionSave,
                      onPressed: () => _submit(repository, expiringRule),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submit(
    StatusRulesRepository repository,
    StatusRule? expiringRule,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final days = int.parse(_thresholdController.text);
    await repository.updateExpiringThreshold(days);
  }
}
