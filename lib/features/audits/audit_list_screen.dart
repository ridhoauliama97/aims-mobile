import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/audit_plan.dart';
import '../auth/permissions.dart';
import '../home/module_access.dart';
import '../session/session_controller.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'audit_list_controller.dart';
import 'checklist_access.dart';
import 'widgets/audit_card.dart';

class AuditListScreen extends ConsumerStatefulWidget {
  const AuditListScreen({super.key});

  @override
  ConsumerState<AuditListScreen> createState() => _AuditListScreenState();
}

class _AuditListScreenState extends ConsumerState<AuditListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref
          .read(auditListControllerProvider.notifier)
          .refresh(silent: true);
      await ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(auditListControllerProvider);
    final profile = ref.watch(currentUserProfileProvider);
    final session = ref.watch(sessionControllerProvider);
    final canVerify =
        profile != null &&
        (profile.roles.contains('SYSTEM_ADMIN') ||
            profile.roles.any(
              (role) => role == 'AUDIT_MANAGER' || role == 'AUDIT_VERIFIER',
            ));

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(profile == null ? 'Audit Saya' : auditListTitle(profile)),
          actions: [
            if (profile != null && canManageChecklists(profile))
              IconButton(
                key: const Key('checklist-templates-entry'),
                tooltip: 'Template checklist',
                onPressed: () => context.push('/audits/checklists'),
                icon: const Icon(Icons.fact_check_outlined),
              ),
            if (profile != null && can(profile, 'audit_programs:read'))
              IconButton(
                key: const Key('audit-programs-entry'),
                tooltip: 'Program audit',
                onPressed: () => context.push('/audits/programs'),
                icon: const Icon(Icons.rule_folder_outlined),
              ),
            if (profile != null && can(profile, 'audit_plans:read'))
              IconButton(
                key: const Key('audit-report-entry'),
                tooltip: 'Laporan audit',
                onPressed: () => context.push('/audits/report'),
                icon: const Icon(Icons.summarize_outlined),
              ),
            if (profile != null && auditShowsAll(profile))
              IconButton(
                key: const Key('audit-dashboard-entry'),
                tooltip: 'Dashboard audit',
                onPressed: () => context.push('/audits/dashboard'),
                icon: const Icon(Icons.insights_outlined),
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Semua'),
              Tab(text: 'Akan datang'),
              Tab(text: 'Berjalan'),
              Tab(text: 'Selesai'),
            ],
          ),
        ),
        floatingActionButton: profile != null &&
                can(profile, 'audit_plans:create')
            ? FloatingActionButton.extended(
                onPressed: () async {
                  final created = await context.push<String>('/audits/new');
                  if (created != null) {
                    await ref
                        .read(auditListControllerProvider.notifier)
                        .refresh();
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Rencana baru'),
              )
            : null,
        body: Column(
          children: [
            Expanded(
              child: AsyncView<AuditListState>(
                value: value,
                onRetry: () =>
                    ref.read(auditListControllerProvider.notifier).refresh(),
                builder: (state) {
                  Future<void> refresh() async {
                    await ref.read(syncControllerProvider.notifier).syncNow();
                    await ref
                        .read(auditListControllerProvider.notifier)
                        .refresh();
                  }

                  void loadMore() {
                    ref.read(auditListControllerProvider.notifier).loadMore();
                  }

                  return Column(
                    children: [
                      const SyncBanner(),
                      if (session is SessionAuthenticated && session.offline)
                        Container(
                          width: double.infinity,
                          color: AimsColors.navy.withValues(alpha: 0.06),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.cloud_off_outlined,
                                size: 16,
                                color: AimsColors.navy,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Mode offline — menampilkan data tersimpan.',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (state.refreshError != null)
                        Container(
                          width: double.infinity,
                          color: AimsColors.pending.withValues(alpha: 0.1),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.wifi_off_outlined,
                                size: 16,
                                color: AimsColors.pending,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Tidak dapat memperbarui. Menampilkan data tersimpan.',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                              TextButton(
                                onPressed: refresh,
                                child: const Text('Coba'),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _PlanList(
                              plans: state.plans,
                              hasMore: state.hasMore,
                              canVerify: canVerify,
                              onRefresh: refresh,
                              onLoadMore: loadMore,
                            ),
                            _PlanList(
                              plans: filterUpcoming(state.plans),
                              hasMore: state.hasMore,
                              canVerify: canVerify,
                              onRefresh: refresh,
                              onLoadMore: loadMore,
                            ),
                            _PlanList(
                              plans: filterRunning(state.plans),
                              hasMore: state.hasMore,
                              canVerify: canVerify,
                              onRefresh: refresh,
                              onLoadMore: loadMore,
                            ),
                            _PlanList(
                              plans: filterDone(state.plans),
                              hasMore: state.hasMore,
                              canVerify: canVerify,
                              onRefresh: refresh,
                              onLoadMore: loadMore,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanList extends StatelessWidget {
  const _PlanList({
    required this.plans,
    required this.hasMore,
    required this.canVerify,
    required this.onRefresh,
    required this.onLoadMore,
  });

  final List<AuditPlanSummary> plans;
  final bool hasMore;
  final bool canVerify;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (plans.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 96),
          children: [
            const Icon(
              Icons.assignment_outlined,
              size: 40,
              color: AimsColors.muted,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada audit untuk Anda',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'Tarik ke bawah untuk memuat ulang.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AimsColors.muted),
            ),
            if (hasMore)
              TextButton(
                onPressed: onLoadMore,
                child: const Text('Muat lebih banyak'),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: plans.length + (hasMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == plans.length) {
            return Padding(
              padding: const EdgeInsets.all(8),
              child: TextButton(
                onPressed: onLoadMore,
                child: const Text('Muat lebih banyak'),
              ),
            );
          }
          final plan = plans[index];
          return Container(
            decoration: BoxDecoration(
              color: AimsColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AimsColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: AuditCard(
              plan: plan,
              needsVerification:
                  canVerify && plan.status == 'completed',
              onTap: () => context.push('/audits/${plan.id}'),
            ),
          );
        },
      ),
    );
  }
}
