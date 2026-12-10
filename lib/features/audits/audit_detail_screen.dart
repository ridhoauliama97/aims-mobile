import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import 'audit_detail_controller.dart';
import '../sync/sync_banner.dart';
import 'start_audit_sheet.dart';
import 'submit_dialog.dart';

class AuditDetailScreen extends ConsumerStatefulWidget {
  const AuditDetailScreen({super.key, required this.planId});

  final String planId;

  @override
  ConsumerState<AuditDetailScreen> createState() => _AuditDetailScreenState();
}

class _AuditDetailScreenState extends ConsumerState<AuditDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(auditDetailControllerProvider(widget.planId).notifier).refresh(),
    );
  }

  Future<void> _submitAudit() async {
    final executionId = ref
        .read(auditDetailControllerProvider(widget.planId))
        .value
        ?.plan
        .execution
        ?.id;
    if (executionId == null) {
      return;
    }
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => SubmitDialog(
        planId: widget.planId,
        executionId: executionId,
      ),
    );
    if (submitted == true && mounted) {
      await ref.read(auditDetailControllerProvider(widget.planId).notifier).refresh();
    }
  }

  Future<void> _startAudit() async {
    final executionId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) => StartAuditSheet(planId: widget.planId),
    );
    if (executionId != null && mounted) {
      await ref.read(auditDetailControllerProvider(widget.planId).notifier).refresh();
      if (mounted) {
        await context.push('/executions/$executionId');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(auditDetailControllerProvider(widget.planId));
    final units = ref.watch(organizationUnitsProvider).value ?? const <String, String>{};
    final users = ref.watch(usersProvider).value ?? const <String, String>{};

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Audit')),
      body: Column(
        children: [
          const SyncBanner(),
          Expanded(
            child: AsyncView<AuditDetailState>(
        value: value,
        onRetry: () =>
            ref.read(auditDetailControllerProvider(widget.planId).notifier).refresh(),
        builder: (state) {
          final plan = state.plan;
          final unitName =
              units[plan.summary.organizationUnitId] ??
              plan.summary.organizationUnitId ??
              '-';
          final auditors = plan.auditors
              .map((auditor) {
                final name = users[auditor.userId] ?? auditor.userId;
                return auditor.isLead ? '$name (Lead)' : name;
              })
              .join(', ');
          final scopes = plan.scopes
              .map((scope) => units[scope.organizationUnitId] ?? scope.organizationUnitId ?? '-')
              .join(', ');

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(auditDetailControllerProvider(widget.planId).notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                if (state.refreshError != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AimsColors.pending.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.wifi_off_outlined, size: 16, color: AimsColors.pending),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Menampilkan data tersimpan. ${state.refreshError!.message}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(plan.summary.planNo, style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 4),
                Text(plan.summary.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: StatusBadge(status: plan.summary.status),
                ),
                const SizedBox(height: 20),
                _InfoBlock(label: 'Tujuan', value: plan.objective),
                _InfoBlock(label: 'Jenis audit', value: plan.auditType),
                _InfoBlock(label: 'Unit', value: unitName),
                _InfoBlock(
                  label: 'Jadwal',
                  value: formatDateRange(plan.summary.plannedStart, plan.summary.plannedEnd),
                ),
                _InfoBlock(label: 'Tim auditor', value: auditors.isEmpty ? '-' : auditors),
                _InfoBlock(label: 'Scope', value: scopes.isEmpty ? '-' : scopes),
                if (plan.schedules.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Jadwal audit', style: Theme.of(context).textTheme.titleMedium),
                  ...plan.schedules.map(
                    (schedule) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${formatDateRange(schedule.scheduledStart, schedule.scheduledEnd)} · ${schedule.status}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text('Temuan', style: Theme.of(context).textTheme.titleMedium),
                if (plan.findings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Belum ada temuan.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                else
                  ...plan.findings.map(
                    (finding) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${finding.findingNo ?? finding.id} — ${finding.title}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
            ),
          ),
        ],
      ),
      bottomNavigationBar: value.value == null
          ? null
          : _ActionBar(
              state: value.value!,
              onStart: _startAudit,
              onOpen: () => context.push('/executions/${value.value!.plan.execution!.id}'),
              onSubmit: _submitAudit,
            ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AimsColors.muted),
          ),
          const SizedBox(height: 2),
          Text(
            value == null || value!.trim().isEmpty ? '-' : value!,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.state,
    required this.onStart,
    required this.onOpen,
    required this.onSubmit,
  });

  final AuditDetailState state;
  final Future<void> Function() onStart;
  final VoidCallback onOpen;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final plan = state.plan;
    Widget? action;
    if (state.canStart) {
      action = FilledButton(
        onPressed: state.starting ? null : onStart,
        child: state.starting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Mulai Audit'),
      );
    } else if (plan.execution != null) {
      action = Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: onOpen,
              child: const Text('Buka Checklist'),
            ),
          ),
          if (state.canSubmit) ...[
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: onSubmit,
                child: const Text('Ajukan Audit'),
              ),
            ),
          ],
        ],
      );
    }
    if (action == null) {
      return const SizedBox.shrink();
    }
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: AimsColors.surface,
          border: Border(top: BorderSide(color: AimsColors.border)),
        ),
        child: action,
      ),
    );
  }
}
