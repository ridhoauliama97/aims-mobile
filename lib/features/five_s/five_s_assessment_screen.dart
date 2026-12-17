import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/five_s_assessment.dart';
import '../../data/outbox/outbox_operation.dart';
import '../../data/outbox/outbox_queue.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'five_s_assessment_controller.dart';
import 'five_s_schedule_controller.dart';
import 'widgets/criterion_card.dart';
import 'widgets/domain_rail.dart';
import 'widgets/five_s_evidence_strip.dart';

class FiveSAssessmentScreen extends ConsumerStatefulWidget {
  const FiveSAssessmentScreen({super.key, required this.assessmentId});

  final String assessmentId;

  @override
  ConsumerState<FiveSAssessmentScreen> createState() =>
      _FiveSAssessmentScreenState();
}

class _FiveSAssessmentScreenState extends ConsumerState<FiveSAssessmentScreen> {
  final Map<String, GlobalKey> _domainKeys = {};
  final Map<String, GlobalKey> _itemKeys = {};
  final Set<String> _invalidItems = {};
  ScrollCacheExtent? _navigationCacheExtent;
  int _activeDomain = 0;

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

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref
          .read(fiveSAssessmentControllerProvider(widget.assessmentId).notifier)
          .refresh();
      await ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  Future<void> _assess() async {
    _flushFocusedField();
    await Future<void>.delayed(Duration.zero);
    if (!mounted || _rejectInvalidScores()) {
      return;
    }
    final controller = ref.read(
      fiveSAssessmentControllerProvider(widget.assessmentId).notifier,
    );
    if (!controller.hasObservationData()) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Lanjut ke penilaian?'),
          content: const Text(
            'Belum ada catatan atau foto. Tetap lanjut ke penilaian lima domain?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Lanjut'),
            ),
          ],
        ),
      );
      if (proceed != true) {
        return;
      }
    }
    await controller.assess();
  }

  void _selectDomain(int index, List<FiveSDomain> domains) {
    setState(() => _activeDomain = index);
    _revealAndScroll(_domainKeys[domains[index].id]);
  }

  void _scrollToItem(String itemId) {
    _revealAndScroll(_itemKeys[itemId]);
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

  Future<void> _calculate() async {
    _flushFocusedField();
    await Future<void>.delayed(Duration.zero);
    if (!mounted || _rejectInvalidScores()) {
      return;
    }
    final controller = ref.read(
      fiveSAssessmentControllerProvider(widget.assessmentId).notifier,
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
                'Lengkapi sebelum hitung skor',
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
    await controller.calculate();
  }

  OutboxOperation? _itemOperation(OutboxQueue? queue, String itemId) {
    final matches =
        queue?.operations
            .where(
              (operation) =>
                  operation.module == OutboxModule.fiveS &&
                  operation.kind == OutboxKind.fiveSItem &&
                  operation.entityId == itemId,
            )
            .toList(growable: false) ??
        const <OutboxOperation>[];
    return matches.isEmpty ? null : matches.first;
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(
      fiveSAssessmentControllerProvider(widget.assessmentId),
    );
    final sync = ref.watch(syncControllerProvider);
    final online = ref.watch(connectivityOnlineProvider).value ?? true;
    final queue = ref.watch(outboxQueueProvider);
    final assessment = value.value?.assessment;
    final scheduleId = assessment?.fiveSScheduleId;
    final scheduleValue = scheduleId == null
        ? null
        : ref.watch(fiveSScheduleControllerProvider(scheduleId));
    final areas = ref.watch(fiveSAreasProvider).value ?? const [];
    final areaLabels = {for (final area in areas) area.id: area.label};
    final areaId = scheduleValue?.value?.schedule.summary.fiveSAreaId;
    final areaLabel = areaId == null ? null : areaLabels[areaId];

    return Scaffold(
      appBar: AppBar(title: const Text('Penilaian 5S')),
      body: AsyncView<FiveSAssessmentState>(
        value: value,
        onRetry: () => ref
            .read(
              fiveSAssessmentControllerProvider(widget.assessmentId).notifier,
            )
            .refresh(),
        builder: (state) {
          final assessment = state.assessment;
          final stage = _stageFor(assessment.status);
          final domains = [...assessment.domains]
            ..sort((a, b) => a.sequenceNo.compareTo(b.sequenceNo));
          for (final domain in domains) {
            _domainKeys.putIfAbsent(domain.id, GlobalKey.new);
          }
          final pending = fiveSPendingCount(queue, widget.assessmentId);
          final controller = ref.read(
            fiveSAssessmentControllerProvider(widget.assessmentId).notifier,
          );

          ({int done, int total}) progressFor(FiveSDomain domain) {
            final items = assessment.items
                .where((item) => item.domainId == domain.id)
                .toList(growable: false);
            final done = items.where((item) {
              if (stage == FiveSStage.observation) {
                return (item.remarks?.trim().isNotEmpty ?? false) ||
                    item.evidenceCount > 0;
              }
              return item.score != null || item.conformityResult != null;
            }).length;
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
                            if (areaLabel != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                areaLabel,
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
                      DomainRail(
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
                                  child: CriterionCard(
                                    item: item,
                                    stage: stage,
                                    pending: sync.pendingItemIds.contains(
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
                                      setState(() {
                                        if (invalid) {
                                          _invalidItems.add(item.id);
                                        } else {
                                          _invalidItems.remove(item.id);
                                        }
                                      });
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
                                    evidence: FiveSEvidenceStrip(
                                      assessmentId: assessment.id,
                                      itemId: item.id,
                                      enabled: stage != FiveSStage.readOnly,
                                      cachedCount: item.evidenceCount,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              _BottomBar(
                status: assessment.status,
                pending: pending,
                transitioning: state.transitioning,
                online: online,
                invalidScores: _invalidItems.isNotEmpty,
                error: state.transitionError,
                onAssess: _assess,
                onCalculate: _calculate,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.status,
    required this.pending,
    required this.transitioning,
    required this.online,
    required this.invalidScores,
    required this.error,
    required this.onAssess,
    required this.onCalculate,
  });

  final String status;
  final int pending;
  final bool transitioning;
  final bool online;
  final bool invalidScores;
  final Object? error;
  final VoidCallback onAssess;
  final VoidCallback onCalculate;

  @override
  Widget build(BuildContext context) {
    final canAssess = status == 'in_progress';
    final canCalculate = status == 'assessment';
    final blocked = pending > 0 || transitioning || !online;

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
            if (canAssess)
              FilledButton(
                onPressed: blocked ? null : onAssess,
                child: transitioning
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Mulai Penilaian Lima Domain'),
              )
            else if (canCalculate)
              FilledButton(
                onPressed: blocked ? null : onCalculate,
                child: transitioning
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Hitung Skor'),
              )
            else
              Text(
                status == 'score_calculation'
                    ? 'Menunggu verifikasi koordinator.'
                    : status == 'completed' || status == 'gap_evaluated'
                    ? 'Penilaian selesai.'
                    : statusLabel(status),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AimsColors.muted),
              ),
            if (!online && (canAssess || canCalculate))
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Butuh koneksi untuk melanjutkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AimsColors.pending),
                ),
              )
            else if (pending > 0)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Sinkronkan dulu sebelum melanjutkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AimsColors.pending),
                ),
              ),
            if (invalidScores)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Ada skor yang tidak valid.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AimsColors.nonComply),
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

FiveSStage _stageFor(String status) {
  return switch (status) {
    'in_progress' => FiveSStage.observation,
    'assessment' => FiveSStage.scoring,
    _ => FiveSStage.readOnly,
  };
}

String _stageMessage(String status) {
  return switch (status) {
    'in_progress' => 'Tahap patroli. Catat kondisi dan foto. Skor diisi pada tahap penilaian lima domain.',
    'assessment' => 'Tahap penilaian lima domain. Isi skor dan hasil kesesuaian tiap kriteria.',
    'score_calculation' =>
      'Skor sudah dihitung. Menunggu verifikasi koordinator.',
    'completed' => 'Penilaian selesai.',
    'gap_evaluated' => 'Evaluasi gap selesai.',
    _ => 'Penilaian 5S.',
  };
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

String _domainScore(FiveSAssessment assessment, String domainId) {
  final matches = assessment.scores
      .where((score) => score.fiveSDomainId == domainId)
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
