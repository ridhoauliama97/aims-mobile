import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../collaboration/comments_section.dart';
import 'audit_detail_controller.dart';
import '../sync/sync_banner.dart';
import 'schedule_audit_sheet.dart';
import 'start_audit_sheet.dart';
import 'submit_dialog.dart';
import 'widgets/plan_finding_card.dart';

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
      () => ref
          .read(auditDetailControllerProvider(widget.planId).notifier)
          .refresh(),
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
      builder: (context) =>
          SubmitDialog(planId: widget.planId, executionId: executionId),
    );
    if (submitted == true && mounted) {
      await ref
          .read(auditDetailControllerProvider(widget.planId).notifier)
          .refresh();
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
      await ref
          .read(auditDetailControllerProvider(widget.planId).notifier)
          .refresh();
      if (mounted) {
        await context.push('/executions/$executionId');
      }
    }
  }

  Future<void> _scheduleAudit() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) => ScheduleAuditSheet(planId: widget.planId),
    );
    if (saved == true && mounted) {
      await ref
          .read(auditDetailControllerProvider(widget.planId).notifier)
          .refresh();
    }
  }

  Future<void> _reschedule() => _commentedTransition(
    'reschedule',
    title: 'Jadwalkan ulang audit?',
    message: 'Jadwal saat ini akan dibatalkan. Setelah ini, buat jadwal baru.',
    confirmLabel: 'Jadwalkan ulang',
  );

  Future<void> _cancel() => _commentedTransition(
    'cancel',
    title: 'Batalkan audit?',
    message: 'Audit akan dibatalkan dan tidak bisa dilanjutkan.',
    confirmLabel: 'Batalkan',
  );

  Future<void> _commentedTransition(
    String action, {
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final comment = await showDialog<String>(
      context: context,
      builder: (context) => _CommentDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
      ),
    );
    if (comment == null) {
      return;
    }
    final controller = ref.read(
      auditDetailControllerProvider(widget.planId).notifier,
    );
    _report(await controller.transition(action, comment: comment));
  }

  Future<void> _close() => _transition(
    'close',
    title: 'Tutup audit?',
    message: 'Status audit akan berubah menjadi Ditutup.',
  );

  Future<void> _transition(
    String action, {
    String? title,
    String? message,
    bool requiresComment = false,
  }) async {
    final controller = ref.read(
      auditDetailControllerProvider(widget.planId).notifier,
    );
    String? comment;
    if (requiresComment) {
      comment = await showDialog<String>(
        context: context,
        builder: (context) => _CommentDialog(
          title: title ?? 'Tolak audit',
          message: message ?? '',
        ),
      );
      if (comment == null) {
        return;
      }
    } else if (title != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: message == null ? null : Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Lanjutkan'),
            ),
          ],
        ),
      );
      if (confirmed != true) {
        return;
      }
    }
    _report(await controller.transition(action, comment: comment));
  }

  void _report(bool ok) {
    if (!mounted) {
      return;
    }
    if (ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Status audit diperbarui.')));
    } else {
      final failure = ref
          .read(auditDetailControllerProvider(widget.planId))
          .value
          ?.transitionError;
      if (failure != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(auditDetailControllerProvider(widget.planId));
    final units =
        ref.watch(organizationUnitsProvider).value ?? const <String, String>{};
    final users = ref.watch(usersProvider).value ?? const <String, String>{};
    final detail = value.value;
    final extraActions = <PopupMenuEntry<String>>[
      if (detail?.canPlan == true)
        const PopupMenuItem(value: 'plan', child: Text('Setujui rencana')),
      if (detail?.canSchedule == true)
        const PopupMenuItem(value: 'schedule', child: Text('Buat jadwal')),
      if (detail?.canReschedule == true)
        const PopupMenuItem(
          value: 'reschedule',
          child: Text('Jadwalkan ulang'),
        ),
      if (detail?.canCancel == true)
        const PopupMenuItem(value: 'cancel', child: Text('Batalkan audit')),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Audit'),
        actions: [
          if (extraActions.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: 'Aksi audit',
              onSelected: (action) {
                if (action == 'plan') {
                  _transition(
                    'plan',
                    title: 'Setujui rencana audit?',
                    message: 'Rencana akan ditetapkan dan siap dijadwalkan.',
                  );
                } else if (action == 'schedule') {
                  _scheduleAudit();
                } else if (action == 'reschedule') {
                  _reschedule();
                } else if (action == 'cancel') {
                  _cancel();
                }
              },
              itemBuilder: (context) => extraActions,
            ),
        ],
      ),
      body: Column(
        children: [
          const SyncBanner(),
          Expanded(
            child: AsyncView<AuditDetailState>(
              value: value,
              onRetry: () => ref
                  .read(auditDetailControllerProvider(widget.planId).notifier)
                  .refresh(),
              builder: (state) {
                final plan = state.plan;
                final unitName =
                    units[plan.summary.organizationUnitId] ??
                    plan.summary.organizationUnitId ??
                    '-';
                final auditors = plan.auditors
                    .map((auditor) {
                      return users[auditor.userId] ?? auditor.userId;
                    })
                    .join(', ');
                final scopes = plan.scopes
                    .map((scope) {
                      final unit =
                          units[scope.organizationUnitId] ??
                          scope.organizationUnitId ??
                          '-';
                      final description = scope.description?.trim() ?? '';
                      return description.isEmpty
                          ? unit
                          : '$unit — $description';
                    })
                    .join('\n');

                return RefreshIndicator(
                  onRefresh: () => ref
                      .read(
                        auditDetailControllerProvider(widget.planId).notifier,
                      )
                      .refresh(),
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
                              const Icon(
                                Icons.wifi_off_outlined,
                                size: 16,
                                color: AimsColors.pending,
                              ),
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
                      Text(
                        plan.summary.planNo,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        plan.summary.title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: StatusBadge(status: plan.summary.status),
                      ),
                      const SizedBox(height: 20),
                      _InfoBlock(label: 'Tujuan', value: plan.objective),
                      _InfoBlock(label: 'Jenis audit', value: plan.auditType),
                      if (plan.programmeName != null)
                        _InfoBlock(
                          label: 'Programme',
                          value: plan.programmeName,
                        ),
                      _InfoBlock(label: 'Unit', value: unitName),
                      _InfoBlock(
                        label: 'Jadwal',
                        value: formatDateRange(
                          plan.summary.plannedStart,
                          plan.summary.plannedEnd,
                        ),
                      ),
                      _InfoBlock(
                        label: 'Tim auditor',
                        value: auditors.isEmpty ? '-' : auditors,
                      ),
                      _InfoBlock(
                        label: 'Scope',
                        value: scopes.isEmpty ? '-' : scopes,
                      ),
                      _InfoBlock(
                        label: 'Kriteria audit',
                        value: plan.auditCriteria,
                      ),
                      _InfoBlock(label: 'Dasar risiko', value: plan.riskBasis),
                      _InfoBlock(
                        label: 'Kepentingan proses',
                        value: plan.processImportance,
                      ),
                      _InfoBlock(
                        label: 'Hasil audit sebelumnya',
                        value: plan.previousResultsSummary,
                      ),
                      _InfoBlock(label: 'Dasar scope', value: plan.scopeBasis),
                      _InfoBlock(
                        label: 'Perubahan yang memengaruhi QMS',
                        value: plan.changesAffectingQms,
                      ),
                      if (plan.schedules.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Jadwal audit',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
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
                      Text(
                        'Temuan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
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
                            padding: const EdgeInsets.only(top: 8),
                            child: PlanFindingCard(
                              finding: finding,
                              onTap: () async {
                                await context.push(
                                  '/capa/findings/${finding.id}',
                                );
                                if (mounted) {
                                  await ref
                                      .read(
                                        auditDetailControllerProvider(
                                          widget.planId,
                                        ).notifier,
                                      )
                                      .refresh();
                                }
                              },
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      CommentsSection(
                        entityType: 'audit_plan',
                        entityId: widget.planId,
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
              onOpen: () => context.push(
                '/executions/${value.value!.plan.execution!.id}',
              ),
              onSubmit: _submitAudit,
              onClose: _close,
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

class _CommentDialog extends StatefulWidget {
  const _CommentDialog({
    required this.title,
    required this.message,
    this.confirmLabel = 'Kirim',
  });

  final String title;
  final String message;
  final String confirmLabel;

  @override
  State<_CommentDialog> createState() => _CommentDialogState();
}

class _CommentDialogState extends State<_CommentDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = 'Komentar wajib diisi.');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.message),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Komentar',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.state,
    required this.onStart,
    required this.onOpen,
    required this.onSubmit,
    required this.onClose,
  });

  final AuditDetailState state;
  final Future<void> Function() onStart;
  final VoidCallback onOpen;
  final VoidCallback onSubmit;
  final Future<void> Function() onClose;

  @override
  Widget build(BuildContext context) {
    final plan = state.plan;
    Widget? action;
    if (state.transitioning) {
      action = const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    } else if (state.canClose) {
      action = FilledButton(
        onPressed: onClose,
        child: const Text('Tutup Audit'),
      );
    } else if (state.canStart) {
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
