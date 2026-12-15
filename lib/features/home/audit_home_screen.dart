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
import 'home_providers.dart';

enum _AuditFilter { all, todo, waiting, overdue }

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
    try {
      await ref.read(auditHomeProvider.future);
    } catch (_) {}
  }

  Future<void> _openRoute(String path) async {
    await context.push<void>(path);
    if (!mounted) {
      return;
    }
    ref.invalidate(auditHomeProvider);
    ref.invalidate(auditPlanDraftProvider);
  }

  Future<void> _openWizard() => _openRoute('/audits/new');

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
    };
  }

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
      appBar: AppBar(title: const Text('Audit Internal')),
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
                return [
                  _FilterChips(
                    summary: data.summary,
                    selected: _filter,
                    onSelected: (filter) => setState(() => _filter = filter),
                  ),
                  const SizedBox(height: 14),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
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
                        onTap: () => _openRoute('/audits/${item.id}'),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      key: const ValueKey('audit-see-all'),
                      onPressed: () => _openRoute('/audits'),
                      child: const Text('Lihat semua audit'),
                    ),
                  ),
                ];
              },
            ),
          ],
        ),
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

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.summary,
    required this.selected,
    required this.onSelected,
  });

  final AuditHomeSummary summary;
  final _AuditFilter selected;
  final ValueChanged<_AuditFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final entries = [
      (_AuditFilter.all, 'Semua', 'audit-filter-all'),
      (
        _AuditFilter.todo,
        'Perlu dikerjakan (${summary.todo})',
        'audit-filter-todo',
      ),
      (
        _AuditFilter.waiting,
        'Menunggu diselesaikan (${summary.waiting})',
        'audit-filter-waiting',
      ),
      (
        _AuditFilter.overdue,
        'Terlambat (${summary.overdue})',
        'audit-filter-overdue',
      ),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in entries)
          ChoiceChip(
            key: ValueKey(entry.$3),
            label: Text(entry.$2),
            selected: selected == entry.$1,
            onSelected: (_) => onSelected(entry.$1),
          ),
      ],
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
                      color: item.overdue
                          ? AimsColors.nonComply
                          : AimsColors.muted,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        item.overdue
                            ? 'Terlambat · ${formatDate(due)}'
                            : 'Jatuh tempo ${formatDate(due)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: item.overdue ? AimsColors.nonComply : null,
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
