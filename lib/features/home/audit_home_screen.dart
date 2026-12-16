import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/audit_home.dart';
import '../audits/audit_plan_draft_store.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';
import 'home_personal.dart';
import 'home_providers.dart';
import 'widgets/home_universal.dart';

enum _AuditFilter { all, todo, waiting, overdue, slaRisk, exception }

class AuditHomeScreen extends ConsumerStatefulWidget {
  const AuditHomeScreen({super.key});

  @override
  ConsumerState<AuditHomeScreen> createState() => _AuditHomeScreenState();
}

class _AuditHomeScreenState extends ConsumerState<AuditHomeScreen> {
  _AuditFilter _filter = _AuditFilter.all;

  Future<void> _refresh() async {
    ref.invalidate(auditPlanDraftProvider);
    ref.invalidate(auditHomeProvider);
    ref.invalidate(homeWorkProvider);
    try {
      await ref.read(auditHomeProvider.future);
    } catch (_) {}
  }

  Future<void> _openRoute(String path, {String? label}) async {
    await ref
        .read(homePersonalProvider.notifier)
        .recordRecent(label ?? path, path);
    if (!mounted) {
      return;
    }
    await context.push<void>(path);
    if (!mounted) {
      return;
    }
    ref.invalidate(auditHomeProvider);
    ref.invalidate(auditPlanDraftProvider);
    ref.invalidate(homeWorkProvider);
  }

  Future<void> _openWizard() =>
      _openRoute('/audits/new', label: 'Rencana audit baru');

  Future<void> _discardDraft() async {
    await ref.read(auditPlanDraftStoreProvider)?.clear();
    ref.invalidate(auditPlanDraftProvider);
  }

  List<AuditHomeItem> _filtered(AuditHome work) {
    return switch (_filter) {
      _AuditFilter.all => work.sortedItems,
      _AuditFilter.todo => work.sortedItems
          .where((item) => item.bucket == AuditHomeBucket.todo)
          .toList(growable: false),
      _AuditFilter.waiting => work.sortedItems
          .where((item) => item.bucket == AuditHomeBucket.waiting)
          .toList(growable: false),
      _AuditFilter.overdue => work.sortedItems
          .where((item) => item.overdue)
          .toList(growable: false),
      _AuditFilter.slaRisk => work.sortedItems
          .where((item) => item.slaRisk)
          .toList(growable: false),
      _AuditFilter.exception => work.sortedItems
          .where((item) => item.exception)
          .toList(growable: false),
    };
  }

  String get _sectionTitle => switch (_filter) {
    _AuditFilter.all => 'Daftar Pekerjaan',
    _AuditFilter.todo => 'Tugas Saya',
    _AuditFilter.waiting => 'Menunggu Diselesaikan',
    _AuditFilter.overdue => 'Terlambat',
    _AuditFilter.slaRisk => 'Risiko SLA',
    _AuditFilter.exception => 'Pengecualian',
  };

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionControllerProvider);
    final profile = switch (session) {
      SessionAuthenticated(:final profile) => profile,
      _ => null,
    };
    final work = ref.watch(auditHomeProvider);
    final draft = ref.watch(auditPlanDraftProvider).value;
    final canCreate =
        profile != null && can(profile, 'audit_plans:create');

    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              key: const ValueKey('audit-new-plan'),
              onPressed: _openWizard,
              icon: const Icon(Icons.add),
              label: const Text('Rencana baru'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            if (draft != null) ...[
              _DraftCard(
                draft: draft,
                onResume: _openWizard,
                onDiscard: _discardDraft,
              ),
              const SizedBox(height: 14),
            ],
            ...work.when<List<Widget>>(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 72),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (error, _) => [
                const Padding(
                  padding: EdgeInsets.only(top: 72),
                  child: Icon(
                    Icons.error_outline,
                    size: 40,
                    color: AimsColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tidak dapat memuat pekerjaan audit.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(auditHomeProvider),
                    child: const Text('Coba lagi'),
                  ),
                ),
              ],
              data: (data) {
                final items = _filtered(data);
                final next = data.sortedItems.isEmpty
                    ? null
                    : data.sortedItems.first;
                return [
                  if (next != null) ...[
                    _NextBestActionCard(
                      item: next,
                      onTap: () => _openRoute(
                        '/audits/${next.id}',
                        label: '${next.code} ${next.title}',
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  _SummaryGrid(
                    summary: data.summary,
                    selected: _filter,
                    onSelected: (filter) => setState(() {
                      _filter = _filter == filter ? _AuditFilter.all : filter;
                    }),
                  ),
                  const SizedBox(height: 14),
                  _ProgressCard(progress: data.progress),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _sectionTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (_filter != _AuditFilter.all)
                        TextButton(
                          onPressed: () =>
                              setState(() => _filter = _AuditFilter.all),
                          child: const Text('Reset filter'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            size: 40,
                            color: AimsColors.muted,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Belum ada audit yang perlu ditindaklanjuti.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    for (final item in items) ...[
                      _AuditWorkCard(
                        item: item,
                        onTap: () => _openRoute(
                          '/audits/${item.id}',
                          label: '${item.code} ${item.title}',
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      key: const ValueKey('audit-see-all'),
                      onPressed: () =>
                          _openRoute('/audits', label: 'Semua audit'),
                      child: const Text('Lihat semua audit'),
                    ),
                  ),
                ];
              },
            ),
            const SizedBox(height: 18),
            HomeUniversalSections(
              showSummary: false,
              showTarget: false,
              onReturned: () async {
                ref.invalidate(auditHomeProvider);
                ref.invalidate(homeWorkProvider);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NextBestActionCard extends StatelessWidget {
  const _NextBestActionCard({required this.item, required this.onTap});

  final AuditHomeItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final due = item.dueDate;
    final reason = item.overdue
        ? (due == null
              ? 'Lewat jadwal'
              : 'Lewat jadwal · ${formatDate(due)}')
        : item.slaRisk
        ? (due == null
              ? 'Mendekati tenggat'
              : 'Mendekati tenggat · ${formatDate(due)}')
        : item.bucket == AuditHomeBucket.waiting
        ? 'Menunggu Anda menyelesaikan'
        : (due == null ? 'Butuh tindakan' : 'Jatuh tempo ${formatDate(due)}');
    return Material(
      key: const ValueKey('audit-next-action'),
      color: AimsColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AimsColors.navy),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'LANGKAH BERIKUTNYA',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: AimsColors.muted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.code,
                      style: textTheme.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: item.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                item.title,
                style: textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                reason,
                style: textTheme.bodySmall?.copyWith(
                  color: item.overdue ? AimsColors.nonComply : AimsColors.muted,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: onTap,
                      child: Text(item.nextAction),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.summary,
    required this.selected,
    required this.onSelected,
  });

  final AuditHomeSummary summary;
  final _AuditFilter selected;
  final ValueChanged<_AuditFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (_AuditFilter.todo, 'Tugas Saya', summary.todo, 'audit-tile-todo'),
      (_AuditFilter.overdue, 'Terlambat', summary.overdue, 'audit-tile-overdue'),
      (
        _AuditFilter.waiting,
        'Menunggu Diselesaikan',
        summary.waiting,
        'audit-tile-waiting',
      ),
      (_AuditFilter.slaRisk, 'SLA Risk', summary.slaRisk, 'audit-tile-sla'),
      (
        _AuditFilter.exception,
        'Pengecualian',
        summary.exceptions,
        'audit-tile-exception',
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final tile in tiles)
              SizedBox(
                width: width,
                child: _SummaryTile(
                  key: ValueKey(tile.$4),
                  label: tile.$2,
                  count: tile.$3,
                  selected: selected == tile.$1,
                  onTap: () => onSelected(tile.$1),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AimsColors.navy.withValues(alpha: 0.06) : AimsColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? AimsColors.navy : AimsColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '$count',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.progress});

  final AuditHomeProgress progress;

  @override
  Widget build(BuildContext context) {
    final value = progress.target > 0
        ? (progress.actual / progress.target).clamp(0.0, 1.0)
        : 0.0;
    return Container(
      key: const ValueKey('audit-progress-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AimsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Target vs Aktual',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                '${progress.percent}%',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AimsColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${progress.actual} dari ${progress.target} audit selesai',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(value: value, minHeight: 6),
          ),
        ],
      ),
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({
    required this.draft,
    required this.onResume,
    required this.onDiscard,
  });

  final AuditPlanDraftSnapshot draft;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final title = draft.title.trim();
    final subtitle = title.isEmpty
        ? 'Langkah ${draft.step}/3'
        : '$title · Langkah ${draft.step}/3';
    return Container(
      key: const ValueKey('audit-draft-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AimsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Draft Rencana Audit',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 13, color: AimsColors.muted),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: onDiscard, child: const Text('Buang')),
              const SizedBox(width: 4),
              FilledButton(onPressed: onResume, child: const Text('Lanjutkan')),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuditWorkCard extends StatelessWidget {
  const _AuditWorkCard({required this.item, required this.onTap});

  final AuditHomeItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final due = item.dueDate;
    final dateColor = item.overdue
        ? AimsColors.nonComply
        : item.slaRisk
        ? AimsColors.pending
        : AimsColors.muted;
    return Material(
      key: ValueKey('audit-item-${item.id}'),
      color: AimsColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AimsColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.code,
                      style: textTheme.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: item.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.title,
                style: textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (due != null) ...[
                    Icon(
                      Icons.event_outlined,
                      size: 15,
                      color: dateColor,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        item.overdue
                            ? 'Terlambat · ${formatDate(due)}'
                            : item.slaRisk
                            ? 'Risiko SLA · ${formatDate(due)}'
                            : 'Jatuh tempo ${formatDate(due)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: item.overdue || item.slaRisk ? dateColor : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ] else if (item.overdue) ...[
                    const Expanded(
                      child: Text(
                        'Terlambat',
                        style: TextStyle(color: AimsColors.nonComply),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  const SizedBox(width: 8),
                  Text(
                    item.nextAction,
                    style: textTheme.labelSmall?.copyWith(
                      color: AimsColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AimsColors.muted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
