import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/p3_assessment.dart';
import '../../data/outbox/outbox_operation.dart';
import '../../data/outbox/outbox_queue.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'p3_assessment_controller.dart';
import 'widgets/p3_criterion_card.dart';
import 'widgets/p3_evidence_strip.dart';
import 'widgets/p3_domain_rail.dart';

class P3AssessmentScreen extends ConsumerStatefulWidget {
  const P3AssessmentScreen({super.key, required this.assessmentId});

  final String assessmentId;

  @override
  ConsumerState<P3AssessmentScreen> createState() => _P3AssessmentScreenState();
}

class _P3AssessmentScreenState extends ConsumerState<P3AssessmentScreen> {
  final Map<String, GlobalKey> _domainKeys = {};
  final Map<String, GlobalKey> _itemKeys = {};
  final Set<String> _invalidItems = {};
  ScrollCacheExtent? _navigationCacheExtent;
  int _activeDomain = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref
          .read(p3AssessmentControllerProvider(widget.assessmentId).notifier)
          .refresh();
      await ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  void _selectDomain(int index, List<P3Domain> domains) {
    setState(() => _activeDomain = index);
    _revealAndScroll(_domainKeys[domains[index].id]);
  }

  void _scrollToItem(String itemId) {
    final assessment = ref
        .read(p3AssessmentControllerProvider(widget.assessmentId))
        .value
        ?.assessment;
    if (assessment != null) {
      final items = assessment.items.where((item) => item.id == itemId);
      if (items.isNotEmpty) {
        final index = assessment.domains.indexWhere(
          (domain) => domain.id == items.first.domainId,
        );
        if (index >= 0) {
          setState(() => _activeDomain = index);
        }
      }
    }
    _revealAndScroll(_itemKeys[itemId]);
  }

  void _flushFocusedField() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  bool _rejectInvalidScores() {
    if (_invalidItems.isEmpty) {
      return false;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ada skor yang tidak valid. Perbaiki dulu.'),
      ),
    );
    return true;
  }

  Future<void> _submit() async {
    _flushFocusedField();
    await Future<void>.delayed(Duration.zero);
    if (!mounted || _rejectInvalidScores()) {
      return;
    }
    final controller = ref.read(
      p3AssessmentControllerProvider(widget.assessmentId).notifier,
    );
    final issues = controller.guardIssues();
    if (issues.isNotEmpty) {
      await showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        backgroundColor: AimsColors.paper,
        builder: (sheetContext) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Text(
                'Lengkapi sebelum kirim',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                '${issues.length} hal perlu dilengkapi.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              for (final issue in issues)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${issue.domainName} · ${issue.criterionNo ?? '-'}',
                  ),
                  subtitle: Text(issue.message),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _scrollToItem(issue.itemId);
                  },
                ),
            ],
          ),
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kirim penilaian?'),
        content: const Text('Penilaian tidak dapat diubah setelah dikirim.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.submit();
    }
  }

  // Mount every card for one frame so a far target has a context, scroll to it,
  // then return to lazy building.
  Future<void> _revealAndScroll(GlobalKey? key) async {
    if (key == null) {
      return;
    }
    setState(
      () => _navigationCacheExtent = const ScrollCacheExtent.pixels(100000),
    );
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) {
      return;
    }
    final target = key.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
    if (!mounted) {
      return;
    }
    setState(() => _navigationCacheExtent = null);
  }

  OutboxOperation? _itemOperation(OutboxQueue? queue, String itemId) {
    final matches =
        queue?.operations
            .where(
              (operation) =>
                  operation.module == OutboxModule.p3 &&
                  operation.kind == OutboxKind.p3Item &&
                  operation.entityId == itemId,
            )
            .toList(growable: false) ??
        const <OutboxOperation>[];
    return matches.isEmpty ? null : matches.first;
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(
      p3AssessmentControllerProvider(widget.assessmentId),
    );
    final sync = ref.watch(syncControllerProvider);
    final online = ref.watch(connectivityOnlineProvider).value ?? true;
    final queue = ref.watch(outboxQueueProvider);
    final employees = ref.watch(p3EmployeesProvider).value ?? const {};

    return Scaffold(
      appBar: AppBar(title: const Text('Penilaian P3')),
      body: AsyncView<P3AssessmentState>(
        value: value,
        onRetry: () => ref
            .read(p3AssessmentControllerProvider(widget.assessmentId).notifier)
            .refresh(),
        builder: (state) {
          final assessment = state.assessment;
          final editable = assessment.status == 'in_progress';
          final domains = [...assessment.domains]
            ..sort((a, b) => a.sequenceNo.compareTo(b.sequenceNo));
          for (final domain in domains) {
            _domainKeys.putIfAbsent(domain.id, GlobalKey.new);
          }
          final pending = p3PendingCount(queue, widget.assessmentId);
          final controller = ref.read(
            p3AssessmentControllerProvider(widget.assessmentId).notifier,
          );
          final leader = employees[assessment.leaderEmployeeId];

          ({int done, int total}) progressFor(P3Domain domain) {
            final items = assessment.items
                .where((item) => item.domainId == domain.id)
                .toList(growable: false);
            final done = items
                .where(
                  (item) => item.score != null || item.conformityResult != null,
                )
                .length;
            return (done: done, total: items.length);
          }

          return Column(
            children: [
              const SyncBanner(),
              Expanded(
                child: ListView(
                  scrollCacheExtent: _navigationCacheExtent,
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    assessment.assessmentNo,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall,
                                  ),
                                ),
                                StatusBadge(status: assessment.status),
                              ],
                            ),
                            if (leader != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                leader,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              _stageMessage(assessment.status),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (state.refreshError != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Text(
                          'Menampilkan data tersimpan. ${state.refreshError!.message}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AimsColors.pending,
                          ),
                        ),
                      ),
                    if (assessment.verificationSummary != null ||
                        assessment.effectivenessResult != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Verifikasi',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              if (assessment.effectivenessResult != null)
                                Text(
                                  'Efektivitas: ${effectivenessLabel(assessment.effectivenessResult)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              if (assessment.verificationSummary != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  assessment.verificationSummary!,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (assessment.scores.isNotEmpty ||
                        assessment.totalScore != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: _Card(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final domain in domains)
                                _ScoreChip(
                                  label:
                                      '${domain.name}: ${_domainScore(assessment, domain.id)}',
                                ),
                              if (assessment.totalScore != null)
                                _ScoreChip(
                                  label:
                                      'Total: ${_formatNumber(assessment.totalScore!)}',
                                  emphasized: true,
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (domains.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      P3DomainRail(
                        domains: domains,
                        activeIndex: _activeDomain.clamp(0, domains.length - 1),
                        progressFor: progressFor,
                        onSelected: (index) => _selectDomain(index, domains),
                      ),
                    ],
                    for (final domain in domains)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: KeyedSubtree(
                          key: _domainKeys[domain.id],
                          child: _DomainSection(
                            title: domain.name,
                            progress: progressFor(domain),
                            children: [
                              for (final item in assessment.items.where(
                                (item) => item.domainId == domain.id,
                              ))
                                KeyedSubtree(
                                  key: _itemKeys.putIfAbsent(
                                    item.id,
                                    GlobalKey.new,
                                  ),
                                  child: P3CriterionCard(
                                    item: item,
                                    editable: editable,
                                    pending: sync.pendingP3ItemIds.contains(
                                      item.id,
                                    ),
                                    failed:
                                        _itemOperation(
                                          queue,
                                          item.id,
                                        )?.failed ??
                                        false,
                                    onChanged: (update) =>
                                        controller.saveItem(item.id, update),
                                    onInvalidChanged: (invalid) {
                                      final changed = invalid
                                          ? _invalidItems.add(item.id)
                                          : _invalidItems.remove(item.id);
                                      if (changed) {
                                        setState(() {});
                                      }
                                    },
                                    onRetry: () {
                                      final operation = _itemOperation(
                                        queue,
                                        item.id,
                                      );
                                      if (operation != null) {
                                        ref
                                            .read(
                                              syncControllerProvider.notifier,
                                            )
                                            .retry(operation);
                                      }
                                    },
                                    onDiscard: () {
                                      final operation = _itemOperation(
                                        queue,
                                        item.id,
                                      );
                                      if (operation != null) {
                                        ref
                                            .read(
                                              syncControllerProvider.notifier,
                                            )
                                            .discard(operation);
                                      }
                                    },
                                    evidence: P3EvidenceStrip(
                                      assessmentId: assessment.id,
                                      itemId: item.id,
                                      enabled: editable,
                                      cachedCount: item.evidenceCount,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (_invalidItems.isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Text(
                          'Ada skor yang tidak valid.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AimsColors.nonComply,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              _SubmitBar(
                status: assessment.status,
                pending: pending,
                submitting: state.submitting,
                online: online,
                submitUnknown: state.submitUnknown,
                error: state.submitError,
                refreshError: state.submitRefreshError,
                onSubmit: _submit,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SubmitBar extends StatelessWidget {
  const _SubmitBar({
    required this.status,
    required this.pending,
    required this.submitting,
    required this.online,
    required this.submitUnknown,
    required this.error,
    required this.refreshError,
    required this.onSubmit,
  });

  final String status;
  final int pending;
  final bool submitting;
  final bool online;
  final bool submitUnknown;
  final Object? error;
  final Object? refreshError;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final editable = status == 'in_progress';
    final blocked = pending > 0 || submitting || !online || submitUnknown;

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
            if (editable)
              FilledButton(
                onPressed: blocked ? null : onSubmit,
                child: submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Kirim Penilaian'),
              )
            else
              Text(
                status == 'submitted' || status == 'verification'
                    ? 'Menunggu verifikasi koordinator.'
                    : status == 'completed'
                    ? 'Penilaian selesai.'
                    : _stageMessage(status),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AimsColors.muted),
              ),
            if (editable && !online)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Butuh koneksi untuk mengirim.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AimsColors.pending),
                ),
              )
            else if (editable && pending > 0)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Sinkronkan dulu sebelum mengirim.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AimsColors.pending),
                ),
              ),
            if (submitUnknown)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Status pengiriman tidak diketahui. Muat ulang.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AimsColors.pending),
                ),
              ),
            if (refreshError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '$refreshError',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AimsColors.pending,
                  ),
                ),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '$error',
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

class _DomainSection extends StatelessWidget {
  const _DomainSection({
    required this.title,
    required this.progress,
    required this.children,
  });

  final String title;
  final ({int done, int total}) progress;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                '${progress.done}/${progress.total}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
          const Divider(height: 20),
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index < children.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  const _ScoreChip({required this.label, this.emphasized = false});

  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final color = emphasized ? AimsColors.blue : AimsColors.slate;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: emphasized
            ? AimsColors.blue.withValues(alpha: 0.10)
            : AimsColors.paper,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: emphasized
              ? AimsColors.blue.withValues(alpha: 0.35)
              : AimsColors.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 12,
          fontWeight: emphasized ? FontWeight.w600 : FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}

String _stageMessage(String status) {
  return switch (status) {
    'in_progress' => 'Isi skor dan hasil kesesuaian tiap kriteria.',
    'submitted' || 'verification' => 'Menunggu verifikasi koordinator.',
    'completed' => 'Penilaian selesai.',
    _ => 'Penilaian P3.',
  };
}

String _domainScore(P3Assessment assessment, String domainId) {
  final matches = assessment.scores
      .where((score) => score.domainId == domainId)
      .toList(growable: false);
  if (matches.isEmpty || matches.first.score == null) {
    return '-';
  }
  return _formatNumber(matches.first.score!);
}

String _formatNumber(double value) {
  return value == value.truncateToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
}
