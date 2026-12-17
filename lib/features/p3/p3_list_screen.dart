import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/p3_schedule.dart';
import '../auth/permissions.dart';
import '../home/module_access.dart';
import '../home/home_providers.dart';
import '../home/widgets/home_header.dart';
import '../session/session_controller.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'p3_list_controller.dart';
import 'widgets/p3_schedule_card.dart';

class P3ListScreen extends ConsumerStatefulWidget {
  const P3ListScreen({super.key});

  @override
  ConsumerState<P3ListScreen> createState() => _P3ListScreenState();
}

class _P3ListScreenState extends ConsumerState<P3ListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(p3ListControllerProvider.notifier).refresh(silent: true);
      await ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(p3ListControllerProvider);
    final profile = ref.watch(currentUserProfileProvider);
    final session = ref.watch(sessionControllerProvider);
    final showHeader = ref.watch(accessibleModulesProvider).length == 1;
    final employees = ref.watch(p3EmployeesProvider).value ?? const {};

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(profile == null ? 'P3 Saya' : p3ListTitle(profile)),
          actions: [
            if (profile != null && can(profile, 'coaching_records:read'))
              IconButton(
                key: const Key('p3-coaching-entry'),
                tooltip: 'Coaching P3',
                onPressed: () => context.push('/p3/coaching'),
                icon: const Icon(Icons.record_voice_over_outlined),
              ),
            if (profile != null && can(profile, 'p3_dashboard:read'))
              IconButton(
                key: const Key('p3-report-entry'),
                tooltip: 'Laporan P3',
                onPressed: () => context.push('/p3/report'),
                icon: const Icon(Icons.summarize_outlined),
              ),
            if (profile != null && can(profile, 'p3_dashboard:read'))
              IconButton(
                key: const Key('p3-dashboard-entry'),
                tooltip: 'Dashboard P3',
                onPressed: () => context.push('/p3/dashboard'),
                icon: const Icon(Icons.insights_outlined),
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Akan datang'),
              Tab(text: 'Berjalan'),
              Tab(text: 'Selesai'),
            ],
          ),
        ),
        floatingActionButton:
            profile != null && can(profile, 'p3_schedules:create')
            ? FloatingActionButton.extended(
                onPressed: () async {
                  final created = await context.push<bool>('/p3/new');
                  if (created == true) {
                    await ref.read(p3ListControllerProvider.notifier).refresh();
                    ref.invalidate(homeDashboardProvider);
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Jadwal baru'),
              )
            : null,
        body: Column(
          children: [
            if (showHeader) const HomeHeader(),
            Expanded(
              child: AsyncView<P3ListState>(
                value: value,
                onRetry: () =>
                    ref.read(p3ListControllerProvider.notifier).refresh(),
                builder: (state) {
                  Future<void> refresh() async {
                    await ref.read(syncControllerProvider.notifier).syncNow();
                    await ref.read(p3ListControllerProvider.notifier).refresh();
                    ref.invalidate(homeDashboardProvider);
                  }

                  void loadMore() {
                    ref.read(p3ListControllerProvider.notifier).loadMore();
                  }

                  String labelFor(P3ScheduleSummary schedule) =>
                      employees[schedule.leaderEmployeeId] ??
                      schedule.title ??
                      'Penilaian P3';

                  Future<void> open(P3ScheduleSummary schedule) async {
                    await context.push('/p3/schedules/${schedule.id}');
                    if (mounted) {
                      await refresh();
                    }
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
                            _P3List(
                              schedules: filterP3Upcoming(state.schedules),
                              hasMore: state.hasMore,
                              labelFor: labelFor,
                              emptyText: 'Belum ada jadwal P3 untuk Anda.',
                              onRefresh: refresh,
                              onLoadMore: loadMore,
                              onOpen: open,
                            ),
                            _P3List(
                              schedules: filterP3Running(state.schedules),
                              hasMore: state.hasMore,
                              labelFor: labelFor,
                              emptyText:
                                  'Tidak ada penilaian yang sedang berjalan.',
                              onRefresh: refresh,
                              onLoadMore: loadMore,
                              onOpen: open,
                            ),
                            _P3List(
                              schedules: filterP3Done(state.schedules),
                              hasMore: state.hasMore,
                              labelFor: labelFor,
                              emptyText: 'Belum ada penilaian yang selesai.',
                              onRefresh: refresh,
                              onLoadMore: loadMore,
                              onOpen: open,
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

class _P3List extends StatelessWidget {
  const _P3List({
    required this.schedules,
    required this.hasMore,
    required this.labelFor,
    required this.emptyText,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onOpen,
  });

  final List<P3ScheduleSummary> schedules;
  final bool hasMore;
  final String Function(P3ScheduleSummary) labelFor;
  final String emptyText;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final Future<void> Function(P3ScheduleSummary) onOpen;

  @override
  Widget build(BuildContext context) {
    if (schedules.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 96),
          children: [
            const Icon(
              Icons.insights_outlined,
              size: 40,
              color: AimsColors.muted,
            ),
            const SizedBox(height: 12),
            Text(
              emptyText,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'Tarik ke bawah untuk memuat ulang.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AimsColors.muted),
            ),
            if (hasMore) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onLoadMore,
                child: const Text('Muat lebih banyak'),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: schedules.length + (hasMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= schedules.length) {
            return TextButton(
              onPressed: onLoadMore,
              child: const Text('Muat lebih banyak'),
            );
          }
          final schedule = schedules[index];
          return Container(
            decoration: BoxDecoration(
              color: AimsColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AimsColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: P3ScheduleCard(
              schedule: schedule,
              leaderLabel: labelFor(schedule),
              onTap: () => onOpen(schedule),
            ),
          );
        },
      ),
    );
  }
}
