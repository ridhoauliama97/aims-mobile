import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/capa_summary.dart';
import '../auth/permissions.dart';
import '../home/module_access.dart';
import '../home/home_providers.dart';
import '../home/widgets/home_header.dart';
import '../session/session_controller.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'capa_list_controller.dart';
import 'finding_list_view.dart';
import 'widgets/capa_card.dart';

class CapaListScreen extends ConsumerStatefulWidget {
  const CapaListScreen({super.key});

  @override
  ConsumerState<CapaListScreen> createState() => _CapaListScreenState();
}

class _CapaListScreenState extends ConsumerState<CapaListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(capaListControllerProvider.notifier).refresh(silent: true);
      await ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  @override
  Widget build(BuildContext context) {
    final showHeader = ref.watch(accessibleModulesProvider).length == 1;
    final profile = ref.watch(currentUserProfileProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Temuan & CAPA'),
          actions: [
            if (profile != null &&
                (can(profile, 'findings:cancel') ||
                    can(profile, 'corrective_actions:cancel')))
              IconButton(
                key: const Key('bulk-action-entry'),
                tooltip: 'Aksi massal',
                onPressed: () async {
                  await context.push<void>('/capa/bulk-actions');
                  if (!mounted) {
                    return;
                  }
                  ref.invalidate(findingListProvider);
                  await ref
                      .read(capaListControllerProvider.notifier)
                      .refresh(silent: true);
                  ref.invalidate(homeDashboardProvider);
                },
                icon: const Icon(Icons.checklist_outlined),
              ),
            if (profile != null && can(profile, 'corrective_actions:read'))
              IconButton(
                key: const Key('capa-summary-entry'),
                tooltip: 'Ringkasan NCR & CAPA',
                onPressed: () => context.push('/capa/summary'),
                icon: const Icon(Icons.insights_outlined),
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Temuan'),
              Tab(text: 'CAPA'),
            ],
          ),
        ),
        body: Column(
          children: [
            if (showHeader) const HomeHeader(),
            const Expanded(
              child: TabBarView(children: [FindingListView(), _CapaTab()]),
            ),
          ],
        ),
      ),
    );
  }
}

class _CapaTab extends ConsumerWidget {
  const _CapaTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(capaListControllerProvider);
    final session = ref.watch(sessionControllerProvider);

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Aktif'),
              Tab(text: 'Verifikasi'),
              Tab(text: 'Selesai'),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (label, source) in const [
                    ('Semua', null),
                    ('Audit', 'audit'),
                    ('5S', '5s'),
                    ('P3', 'p3'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: value.value?.sourceModule == source,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => ref
                            .read(capaListControllerProvider.notifier)
                            .setSource(source),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: AsyncView<CapaListState>(
              value: value,
              onRetry: () =>
                  ref.read(capaListControllerProvider.notifier).refresh(),
              builder: (state) {
                Future<void> refresh() async {
                  await ref.read(syncControllerProvider.notifier).syncNow();
                  await ref.read(capaListControllerProvider.notifier).refresh();
                  ref.invalidate(homeDashboardProvider);
                }

                void loadMore() {
                  ref.read(capaListControllerProvider.notifier).loadMore();
                }

                Future<void> open(CapaSummary capa) async {
                  await context.push('/capa/${capa.id}');
                  if (context.mounted) {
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
                          _CapaList(
                            items: filterCapaActive(state.items),
                            hasMore: state.hasMore,
                            emptyText: 'Tidak ada CAPA aktif.',
                            onRefresh: refresh,
                            onLoadMore: loadMore,
                            onOpen: open,
                          ),
                          _CapaList(
                            items: filterCapaVerification(state.items),
                            hasMore: state.hasMore,
                            emptyText: 'Tidak ada CAPA menunggu verifikasi.',
                            onRefresh: refresh,
                            onLoadMore: loadMore,
                            onOpen: open,
                          ),
                          _CapaList(
                            items: filterCapaDone(state.items),
                            hasMore: state.hasMore,
                            emptyText: 'Belum ada CAPA selesai.',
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
    );
  }
}

class _CapaList extends StatelessWidget {
  const _CapaList({
    required this.items,
    required this.hasMore,
    required this.emptyText,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onOpen,
  });

  final List<CapaSummary> items;
  final bool hasMore;
  final String emptyText;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final Future<void> Function(CapaSummary) onOpen;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 96),
          children: [
            const Icon(
              Icons.assignment_turned_in_outlined,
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
        itemCount: items.length + (hasMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= items.length) {
            return TextButton(
              onPressed: onLoadMore,
              child: const Text('Muat lebih banyak'),
            );
          }
          final capa = items[index];
          return Container(
            decoration: BoxDecoration(
              color: AimsColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AimsColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: CapaCard(capa: capa, onTap: () => onOpen(capa)),
          );
        },
      ),
    );
  }
}
