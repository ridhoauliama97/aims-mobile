import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../session/session_controller.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'capa_detail_controller.dart';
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

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(capaDetailControllerProvider(widget.capaId));
    final session = ref.watch(sessionControllerProvider);
    final online = ref.watch(connectivityOnlineProvider).value ?? true;
    final queue = ref.watch(outboxQueueProvider);
    final users = ref.watch(usersProvider).value ?? const {};
    final employees = ref.watch(employeesProvider).value ?? const {};

    return Scaffold(
      appBar: AppBar(title: const Text('Detail CAPA')),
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
                  ],
                ),
              ),
              _StatusBar(status: detail.status, pending: pending),
            ],
          );
        },
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.status, required this.pending});

  final String status;
  final int pending;

  @override
  Widget build(BuildContext context) {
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
            Text(
              statusLabel(status),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AimsColors.muted),
            ),
            if (pending > 0)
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
          ],
        ),
      ),
    );
  }
}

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
