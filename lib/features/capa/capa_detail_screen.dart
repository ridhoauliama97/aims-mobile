import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/capa_detail.dart';
import '../collaboration/comments_section.dart';
import '../session/session_controller.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'capa_detail_controller.dart';
import 'capa_transition_guard.dart';
import 'widgets/capa_due_date_dialog.dart';
import 'widgets/capa_evidence_strip.dart';
import 'widgets/capa_plan_form.dart';
import 'widgets/capa_root_causes_card.dart';

class CapaDetailScreen extends ConsumerStatefulWidget {
  const CapaDetailScreen({super.key, required this.capaId});

  final String capaId;

  @override
  ConsumerState<CapaDetailScreen> createState() => _CapaDetailScreenState();
}

class _CapaDetailScreenState extends ConsumerState<CapaDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref
          .read(capaDetailControllerProvider(widget.capaId).notifier)
          .refresh();
      await ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  Future<void> _performAction(String action) async {
    final controller = ref.read(
      capaDetailControllerProvider(widget.capaId).notifier,
    );
    final detail = ref
        .read(capaDetailControllerProvider(widget.capaId))
        .value
        ?.detail;
    if (detail == null) {
      return;
    }
    if (action == 'plan') {
      final issues = capaPlanIssues(detail);
      if (issues.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Lengkapi rencana'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final issue in issues)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• ${issue.message}'),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
        return;
      }
    }
    if (action == 'submit') {
      final ok = await controller.hasEvidence();
      if (!mounted) {
        return;
      }
      if (ok == null) {
        return;
      }
      if (!ok) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Bukti belum ada'),
            content: const Text(
              'Tambahkan minimal satu bukti implementasi sebelum mengirim.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
        return;
      }
    }
    if (!mounted) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lanjutkan aksi?'),
        content: const Text('Status CAPA akan berubah.'),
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
    if (confirmed == true) {
      await controller.transition(action);
    }
  }

  Future<void> _beginVerification() async {
    final controller = ref.read(
      capaDetailControllerProvider(widget.capaId).notifier,
    );
    await controller.transition('begin_verification');
  }

  Future<void> _closeCapa() async {
    final detail = ref
        .read(capaDetailControllerProvider(widget.capaId))
        .value
        ?.detail;
    if (detail == null) {
      return;
    }
    if (detail.effectivenessReviewRequired && !detail.hasEffectiveReview) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Review efektivitas diperlukan'),
          content: const Text(
            'Catat review efektivitas dengan hasil efektif sebelum menutup CAPA.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tutup CAPA?'),
        content: const Text(
          'CAPA akan ditutup dan tidak bisa diubah lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Tutup CAPA'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref
          .read(capaDetailControllerProvider(widget.capaId).notifier)
          .transition('close');
    }
  }

  Future<void> _cancelCapa() async {
    final comment = await showDialog<String>(
      context: context,
      builder: (context) => const _CapaRejectDialog(
        title: 'Batalkan CAPA',
        message: 'CAPA akan dibatalkan dan tidak bisa dilanjutkan.',
        confirmLabel: 'Batalkan',
        fieldKey: Key('capa-cancel-comment'),
      ),
    );
    if (comment == null || !mounted) {
      return;
    }
    await ref
        .read(capaDetailControllerProvider(widget.capaId).notifier)
        .transition('cancel', comment: comment);
  }

  Future<void> _rejectCapa() async {
    final comment = await showDialog<String>(
      context: context,
      builder: (context) => const _CapaRejectDialog(),
    );
    if (comment == null || !mounted) {
      return;
    }
    await ref
        .read(capaDetailControllerProvider(widget.capaId).notifier)
        .transition('reject', comment: comment);
  }

  Future<void> _recordEffectiveness() async {
    final result = await showDialog<({bool isEffective, String comment})>(
      context: context,
      builder: (context) => const _EffectivenessDialog(),
    );
    if (result == null || !mounted) {
      return;
    }
    await ref
        .read(capaDetailControllerProvider(widget.capaId).notifier)
        .recordEffectiveness(
          isEffective: result.isEffective,
          comment: result.comment,
        );
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(capaDetailControllerProvider(widget.capaId));
    final session = ref.watch(sessionControllerProvider);
    final online = ref.watch(connectivityOnlineProvider).value ?? true;
    final queue = ref.watch(outboxQueueProvider);
    final users = ref.watch(usersProvider).value ?? const {};
    final employees = ref.watch(employeesProvider).value ?? const {};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail CAPA'),
        actions: [
          if (value.value?.detail.canCancel == true)
            PopupMenuButton<String>(
              tooltip: 'Aksi CAPA',
              onSelected: (action) {
                if (action == 'cancel') {
                  _cancelCapa();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'cancel', child: Text('Batalkan CAPA')),
              ],
            ),
        ],
      ),
      body: AsyncView<CapaDetailState>(
        value: value,
        onRetry: () => ref
            .read(capaDetailControllerProvider(widget.capaId).notifier)
            .refresh(),
        builder: (state) {
          final detail = state.detail;
          final canEdit = detail.isEditable && capaCanUpdate(session);
          final controller = ref.read(
            capaDetailControllerProvider(widget.capaId).notifier,
          );
          final pending = capaPendingCount(queue, widget.capaId);
          final assignment = detail.assignment;
          final owner = assignment?.assigneeUserId != null
              ? users[assignment!.assigneeUserId] ?? assignment.assigneeUserId
              : assignment?.assigneeEmployeeId != null
              ? employees[assignment!.assigneeEmployeeId] ??
                    assignment.assigneeEmployeeId
              : null;

          return Column(
            children: [
              const SyncBanner(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  detail.actionNo,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.labelSmall,
                                ),
                              ),
                              StatusBadge(status: detail.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            detail.title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ],
                      ),
                    ),
                    if (detail.finding != null) ...[
                      const SizedBox(height: 12),
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Temuan',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${detail.finding!.findingNo ?? '-'} · ${detail.finding!.title}',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 4),
                            StatusBadge(status: detail.finding!.status),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoBlock(
                            label: 'Penanggung jawab',
                            value: owner,
                          ),
                          const Divider(height: 20),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _InfoBlock(
                                label: 'Jatuh tempo',
                                value: detail.dueDate == null
                                    ? '-'
                                    : formatDate(detail.dueDate!),
                              ),
                              if (canEdit)
                                TextButton(
                                  onPressed: online
                                      ? () async {
                                          final result =
                                              await showCapaDueDateDialog(
                                                context,
                                                current: detail.dueDate,
                                              );
                                          if (result != null) {
                                            await controller.changeDueDate(
                                              result.dueDate,
                                              result.reason,
                                            );
                                          }
                                        }
                                      : null,
                                  child: const Text('Ubah jatuh tempo'),
                                ),
                              if (canEdit && !online)
                                const Text(
                                  'Butuh koneksi untuk mengubah jatuh tempo.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AimsColors.pending,
                                  ),
                                ),
                              ...capaDueDateHistoryWidgets(detail.dueDateHistory),
                            ],
                          ),
                          const Divider(height: 20),
                          _InfoBlock(
                            label: 'Review efektivitas',
                            value: detail.effectivenessReviewRequired
                                ? 'Diperlukan'
                                : 'Tidak diperlukan',
                          ),
                          if (detail.actionType != null) ...[
                            const Divider(height: 20),
                            _InfoBlock(
                              label: 'Jenis tindakan',
                              value: detail.actionType,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rencana tindakan',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Divider(height: 20),
                          CapaPlanForm(
                            detail: detail,
                            editable: canEdit,
                            onChanged: (update) => ref
                                .read(
                                  capaDetailControllerProvider(
                                    widget.capaId,
                                  ).notifier,
                                )
                                .saveField(update),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Card(
                      child: CapaRootCausesCard(
                        rootCauses: detail.rootCauses,
                        enabled: canEdit && online,
                        disabledMessage: canEdit && !online
                            ? 'Butuh koneksi untuk mengubah akar masalah.'
                            : null,
                        onAdd: (description, {method, isPrimary = false}) =>
                            controller.addRootCause(
                              description,
                              method: method,
                              isPrimary: isPrimary,
                            ),
                        onEdit:
                            (
                              rootCauseId,
                              description, {
                              method,
                              isPrimary = false,
                            }) => controller.updateRootCause(
                              rootCauseId,
                              description,
                              method: method,
                              isPrimary: isPrimary,
                            ),
                        onDelete: controller.deleteRootCause,
                      ),
                    ),
                    if (state.actionError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        state.actionError!.message,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AimsColors.nonComply,
                        ),
                      ),
                    ],
                    if (detail.status == 'verification' &&
                        detail.effectivenessReviewRequired) ...[
                      const SizedBox(height: 12),
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Review efektivitas',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              detail.hasEffectiveReview
                                  ? 'Review efektivitas sudah dicatat efektif.'
                                  : 'Review efektivitas diperlukan sebelum CAPA ditutup.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: online && pending == 0
                                  ? _recordEffectiveness
                                  : null,
                              icon: const Icon(Icons.fact_check_outlined, size: 18),
                              label: const Text('Catat Efektivitas'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _Card(
                      child: CapaEvidenceStrip(
                        capaId: detail.id,
                        enabled: canEdit,
                      ),
                    ),
                    if (detail.verifications.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hasil verifikasi',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            for (final verification
                                in detail.verifications) ...[
                              const Divider(height: 20),
                              StatusBadge(
                                status: verification.decision ?? '',
                              ),
                              const SizedBox(height: 4),
                              Text(
                                verification.comment ?? '-',
                                style: Theme.of(
                                  context,
                                ).textTheme.bodySmall,
                              ),
                              if (verification.verifierUserId.isNotEmpty ||
                                  verification.verifiedAt != null)
                                Text(
                                  [
                                    if (verification.verifierUserId.isNotEmpty)
                                      users[verification.verifierUserId] ??
                                          verification.verifierUserId,
                                    if (verification.verifiedAt != null)
                                      formatDate(verification.verifiedAt!),
                                  ].join(' · '),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AimsColors.muted,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (detail.effectivenessReviews.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Review efektivitas',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            for (final review
                                in detail.effectivenessReviews) ...[
                              const Divider(height: 20),
                              Text(
                                review.isEffective == true
                                    ? 'Efektif'
                                    : 'Tidak efektif',
                                style: Theme.of(
                                  context,
                                ).textTheme.bodyMedium,
                              ),
                              if (review.comment != null)
                                Text(
                                  review.comment!,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodySmall,
                                ),
                              if ((review.reviewerUserId?.isNotEmpty ?? false) ||
                                  review.reviewedAt != null)
                                Text(
                                  [
                                    if (review.reviewerUserId?.isNotEmpty ??
                                        false)
                                      users[review.reviewerUserId!] ??
                                          review.reviewerUserId!,
                                    if (review.reviewedAt != null)
                                      formatDate(review.reviewedAt!),
                                  ].join(' · '),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AimsColors.muted,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (state.refreshError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        state.refreshError!.message,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AimsColors.nonComply,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    CommentsSection(
                      entityType: 'corrective_action',
                      entityId: widget.capaId,
                    ),
                  ],
                ),
              ),
              _ActionBar(
                action: _ownerAction(detail),
                verifierBegin:
                    detail.status == 'submitted_for_verification' &&
                    detail.canBeginVerification,
                verifierClose:
                    detail.status == 'verification' && detail.canClose,
                verifierReject:
                    detail.status == 'verification' && detail.canReject,
                onBeginVerification: _beginVerification,
                onClose: _closeCapa,
                onReject: _rejectCapa,
                online: online,
                pending: pending,
                transitioning: state.transitioning,
                actionUnknown: state.actionUnknown,
                actionRefreshError: state.actionRefreshError,
                actionError: state.actionError,
                status: detail.status,
                onPressed: _performAction,
                onReload: () => ref
                    .read(
                      capaDetailControllerProvider(widget.capaId).notifier,
                    )
                    .refresh(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.action,
    required this.verifierBegin,
    required this.verifierClose,
    required this.verifierReject,
    required this.onBeginVerification,
    required this.onClose,
    required this.onReject,
    required this.online,
    required this.pending,
    required this.transitioning,
    required this.actionUnknown,
    required this.actionRefreshError,
    required this.actionError,
    required this.status,
    required this.onPressed,
    required this.onReload,
  });

  final String? action;
  final bool verifierBegin;
  final bool verifierClose;
  final bool verifierReject;
  final VoidCallback onBeginVerification;
  final VoidCallback onClose;
  final VoidCallback onReject;
  final bool online;
  final int pending;
  final bool transitioning;
  final bool actionUnknown;
  final AppFailure? actionRefreshError;
  final AppFailure? actionError;
  final String status;
  final ValueChanged<String> onPressed;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final blocked =
        !online ||
        pending > 0 ||
        transitioning ||
        actionUnknown ||
        actionRefreshError != null;

    final hasAction =
        action != null || verifierBegin || verifierClose || verifierReject;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: AimsColors.surface,
          border: Border(top: BorderSide(color: AimsColors.border)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (action != null)
              FilledButton(
                onPressed: blocked ? null : () => onPressed(action!),
                child: transitioning
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_ownerActionLabel(action!)),
              )
            else if (verifierBegin)
              FilledButton(
                onPressed: blocked ? null : onBeginVerification,
                child: transitioning
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Mulai Verifikasi'),
              )
            else if (verifierClose || verifierReject)
              Row(
                children: [
                  if (verifierReject) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: blocked ? null : onReject,
                        child: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (verifierClose)
                    Expanded(
                      child: FilledButton(
                        onPressed: blocked ? null : onClose,
                        child: transitioning
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Tutup CAPA'),
                      ),
                    ),
                ],
              )
            else
              Text(
                status == 'submitted_for_verification' ||
                        status == 'verification'
                    ? 'Menunggu verifikasi.'
                    : status == 'closed'
                    ? 'CAPA selesai.'
                    : status == 'cancelled'
                    ? 'CAPA dibatalkan.'
                    : statusLabel(status),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AimsColors.muted,
                ),
              ),
            if (hasAction && !online)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Butuh koneksi untuk melanjutkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AimsColors.pending,
                  ),
                ),
              )
            else if (hasAction && pending > 0)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Sinkronkan dulu sebelum melanjutkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AimsColors.pending,
                  ),
                ),
              ),
            if (actionUnknown)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Status tidak diketahui. Muat ulang.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AimsColors.pending,
                  ),
                ),
              ),
            if (actionRefreshError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  actionRefreshError!.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AimsColors.pending,
                  ),
                ),
              ),
            if (actionUnknown || actionRefreshError != null)
              TextButton(
                onPressed: onReload,
                child: const Text('Muat ulang'),
              ),
            if (actionError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  actionError!.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AimsColors.nonComply,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String? _ownerAction(CapaDetail detail) {
  final actions = detail.actions.map((action) => action.actionCode).toSet();
  if (detail.status == 'open' && actions.contains('analyze')) {
    return 'analyze';
  }
  if (detail.status == 'root_cause_analysis' && actions.contains('plan')) {
    return 'plan';
  }
  if ((detail.status == 'action_planned' || detail.status == 'rejected') &&
      actions.contains('implement')) {
    return 'implement';
  }
  if (detail.status == 'implementation' && actions.contains('submit')) {
    return 'submit';
  }
  return null;
}

String _ownerActionLabel(String action) => switch (action) {
  'analyze' => 'Mulai Analisis',
  'plan' => 'Tetapkan Rencana',
  'implement' => 'Mulai Implementasi',
  'submit' => 'Ajukan Verifikasi',
  _ => action,
};

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AimsColors.border),
      ),
      child: child,
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          value == null || value!.trim().isEmpty ? '-' : value!,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _EffectivenessDialog extends StatefulWidget {
  const _EffectivenessDialog();

  @override
  State<_EffectivenessDialog> createState() => _EffectivenessDialogState();
}

class _EffectivenessDialogState extends State<_EffectivenessDialog> {
  final _comment = TextEditingController();
  bool _effective = true;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop((
      isEffective: _effective,
      comment: _comment.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Review Efektivitas CAPA'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              key: const Key('capa-effectiveness-switch'),
              contentPadding: EdgeInsets.zero,
              value: _effective,
              title: const Text('Tindakan efektif'),
              subtitle: Text(
                _effective
                    ? 'Tindakan mencegah masalah terulang.'
                    : 'Tindakan belum efektif.',
              ),
              onChanged: (value) => setState(() => _effective = value),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('capa-effectiveness-comment'),
              controller: _comment,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Komentar'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}

class _CapaRejectDialog extends StatefulWidget {
  const _CapaRejectDialog({
    this.title = 'Tolak CAPA',
    this.message =
        'CAPA akan dikembalikan ke pemilik untuk diperbaiki.',
    this.confirmLabel = 'Tolak',
    this.fieldKey = const Key('capa-reject-comment'),
  });

  final String title;
  final String message;
  final String confirmLabel;
  final Key fieldKey;

  @override
  State<_CapaRejectDialog> createState() => _CapaRejectDialogState();
}

class _CapaRejectDialogState extends State<_CapaRejectDialog> {
  final _comment = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _submit() {
    final comment = _comment.text.trim();
    if (comment.isEmpty) {
      setState(() => _error = 'Komentar wajib diisi.');
      return;
    }
    Navigator.of(context).pop(comment);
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
            key: widget.fieldKey,
            controller: _comment,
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
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
