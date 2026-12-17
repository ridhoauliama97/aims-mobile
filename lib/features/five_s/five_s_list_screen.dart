import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/five_s_schedule.dart';
import '../auth/permissions.dart';
import '../home/module_access.dart';
import '../home/home_providers.dart';
import '../home/widgets/home_header.dart';
import '../session/session_controller.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'five_s_list_controller.dart';
import 'widgets/five_s_schedule_card.dart';

class FiveSListScreen extends ConsumerStatefulWidget {
  const FiveSListScreen({super.key});

  @override
  ConsumerState<FiveSListScreen> createState() => _FiveSListScreenState();
}

class _FiveSListScreenState extends ConsumerState<FiveSListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref
          .read(fiveSListControllerProvider.notifier)
          .refresh(silent: true);
      await ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(fiveSListControllerProvider);
    final profile = ref.watch(currentUserProfileProvider);
    final session = ref.watch(sessionControllerProvider);
    final showHeader = ref.watch(accessibleModulesProvider).length == 1;
    final areas = ref.watch(fiveSAreasProvider).value ?? const [];
    final areaLabels = {for (final area in areas) area.id: area.label};

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(profile == null ? '5S Saya' : fiveSListTitle(profile)),
          actions: [
            if (profile != null && can(profile, 'five_s_templates:read'))
              IconButton(
                key: const Key('five-s-templates-entry'),
                tooltip: 'Template 5S',
                onPressed: () => context.push('/five-s/templates'),
                icon: const Icon(Icons.fact_check_outlined),
              ),
            if (profile != null && can(profile, 'five_s_dashboard:read'))
              IconButton(
                key: const Key('five-s-report-entry'),
                tooltip: 'Laporan 5S',
                onPressed: () => context.push('/five-s/report'),
                icon: const Icon(Icons.summarize_outlined),
              ),
            if (profile != null && can(profile, 'five_s_dashboard:read'))
              IconButton(
                key: const Key('five-s-dashboard-entry'),
                tooltip: 'Dashboard 5S',
                onPressed: () => context.push('/five-s/dashboard'),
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
            profile != null && can(profile, 'five_s_schedules:create')
            ? FloatingActionButton.extended(
                onPressed: () async {
                  final created = await context.push<bool>('/five-s/new');
                  if (created == true) {
                    await ref
                        .read(fiveSListControllerProvider.notifier)
                        .refresh();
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
              child: AsyncView<FiveSListState>(
                value: value,
                onRetry: () =>
                    ref.read(fiveSListControllerProvider.notifier).refresh(),
                builder: (state) {
                  Future<void> refresh() async {
                    await ref.read(syncControllerProvider.notifier).syncNow();
                    await ref
                        .read(fiveSListControllerProvider.notifier)
                        .refresh();
                    ref.invalidate(homeDashboardProvider);
                  }

                  void loadMore() {
                    ref.read(fiveSListControllerProvider.notifier).loadMore();
                  }

                  String labelFor(FiveSScheduleSummary schedule) =>
                      areaLabels[schedule.fiveSAreaId] ??
                      schedule.title ??
                      'Patroli 5S';

                  Future<void> open(FiveSScheduleSummary schedule) async {
                    await context.push('/five-s/schedules/${schedule.id}');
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
                            _FiveSList(
                              schedules: filterFiveSUpcoming(state.schedules),
                              hasMore: state.hasMore,
                              labelFor: labelFor,
                              emptyText: 'Belum ada jadwal 5S untuk Anda.',
                              onRefresh: refresh,
                              onLoadMore: loadMore,
                              onOpen: open,
                            ),
                            _FiveSList(
                              schedules: filterFiveSRunning(state.schedules),
                              hasMore: state.hasMore,
                              labelFor: labelFor,
                              emptyText:
                                  'Tidak ada jadwal yang sedang berjalan.',
                              onRefresh: refresh,
                              onLoadMore: loadMore,
                              onOpen: open,
                            ),
                            _FiveSList(
                              schedules: filterFiveSDone(state.schedules),
                              hasMore: state.hasMore,
                              labelFor: labelFor,
                              emptyText: 'Belum ada jadwal yang selesai.',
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

class _FiveSList extends StatelessWidget {
  const _FiveSList({
    required this.schedules,
    required this.hasMore,
    required this.labelFor,
    required this.emptyText,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onOpen,
  });

  final List<FiveSScheduleSummary> schedules;
  final bool hasMore;
  final String Function(FiveSScheduleSummary) labelFor;
  final String emptyText;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final Future<void> Function(FiveSScheduleSummary) onOpen;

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
              Icons.grid_view_outlined,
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
        itemCount: schedules.length + (hasMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == schedules.length) {
            return Padding(
              padding: const EdgeInsets.all(8),
              child: TextButton(
                onPressed: onLoadMore,
                child: const Text('Muat lebih banyak'),
              ),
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
            child: FiveSScheduleCard(
              schedule: schedule,
              areaLabel: labelFor(schedule),
              onTap: () => onOpen(schedule),
            ),
          );
        },
      ),
    );
  }
}
