import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/capa_dashboard.dart';
import '../../data/models/capa_summary.dart';
import '../../data/models/finding.dart';

const _capaStatusLabels = <String, String>{
  'open': 'Terbuka',
  'root_cause_analysis': 'Analisis akar masalah',
  'action_planned': 'Rencana tindakan',
  'implementation': 'Implementasi',
  'submitted_for_verification': 'Menunggu verifikasi',
  'verification': 'Verifikasi',
  'rejected': 'Ditolak',
  'closed': 'Selesai',
  'cancelled': 'Dibatalkan',
};

const _capaStatusOrder = [
  'open',
  'root_cause_analysis',
  'action_planned',
  'implementation',
  'submitted_for_verification',
  'verification',
  'rejected',
  'closed',
  'cancelled',
];

const _sourceLabels = <String, String>{
  'audit': 'Audit',
  '5s': '5S',
  'p3': 'P3',
  'manual': 'Manual',
  'lainnya': 'Lainnya',
};

final capaSummaryProvider = FutureProvider.autoDispose<CapaDashboardData>((
  ref,
) async {
  final repository = ref.watch(capaRepositoryProvider);
  if (repository == null) {
    return CapaDashboardData.fromCapas(const [], now: DateTime.now());
  }
  final rows = await repository.listAll();
  return CapaDashboardData.fromCapas(rows, now: DateTime.now());
});

final capaFindingsProvider = FutureProvider.autoDispose<List<Finding>>((
  ref,
) async {
  final repository = ref.watch(findingRepositoryProvider);
  final items = <Finding>[];
  var page = 1;
  while (page <= 20) {
    final result = await repository.list(page: page, pageSize: 50);
    items.addAll(result.items);
    if (items.length >= result.total || result.items.isEmpty) {
      break;
    }
    page += 1;
  }
  return List.unmodifiable(items);
});

class CapaSummaryScreen extends ConsumerWidget {
  const CapaSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(capaSummaryProvider);
    final findingsValue = ref.watch(capaFindingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ringkasan NCR & CAPA'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(capaSummaryProvider);
              ref.invalidate(capaFindingsProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<CapaDashboardData>(
        value: value,
        onRetry: () => ref.invalidate(capaSummaryProvider),
        builder: (data) {
          final findings = findingsValue.value ?? const <Finding>[];
          final today = DateTime.now();
          final todayDay = DateTime(today.year, today.month, today.day);
          final openFindings = findings
              .where(
                (f) => f.status != 'closed' && f.status != 'cancelled',
              )
              .toList(growable: false);
          final overdueFindings = openFindings
              .where(
                (f) =>
                    f.dueDate != null &&
                    DateTime(
                      f.dueDate!.year,
                      f.dueDate!.month,
                      f.dueDate!.day,
                    ).isBefore(todayDay),
              )
              .toList(growable: false);
          final closedFindings = findings
              .where((f) => f.status == 'closed')
              .length;
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(capaSummaryProvider);
              ref.invalidate(capaFindingsProvider);
              try {
                await Future.wait([
                  ref.read(capaSummaryProvider.future),
                  ref.read(capaFindingsProvider.future),
                ]);
              } catch (_) {
                // The error state is rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                MetricGrid(
                  items: [
                    DashboardMetric(label: 'Total CAPA', value: '${data.total}'),
                    DashboardMetric(
                      label: 'CAPA aktif',
                      value: '${data.active}',
                    ),
                    DashboardMetric(
                      label: 'Terlambat',
                      value: '${data.overdue}',
                    ),
                    DashboardMetric(
                      label: 'Jatuh tempo ≤7 hari',
                      value: '${data.dueSoon}',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DashboardSection(
                  title: 'Status CAPA',
                  child: DashboardStatusCounts(
                    counts: data.statusCounts,
                    labels: _capaStatusLabels,
                    order: _capaStatusOrder,
                    emptyText: 'Belum ada data CAPA.',
                  ),
                ),
                DashboardSection(
                  title: 'Umur CAPA terbuka',
                  child: DashboardKeyValueList(
                    rows: [
                      for (final entry in data.agingBuckets.entries)
                        (
                          label: entry.key == 'Tanpa tanggal'
                              ? entry.key
                              : '${entry.key} hari',
                          value: '${entry.value}',
                        ),
                    ],
                  ),
                ),
                DashboardSection(
                  title: 'Sumber temuan',
                  child: data.sourceCounts.isEmpty
                      ? const Text(
                          'Belum ada sumber temuan.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : DashboardKeyValueList(
                          rows: [
                            for (final entry in data.sourceCounts.entries)
                              (
                                label: _sourceLabels[entry.key] ?? entry.key,
                                value: '${entry.value}',
                              ),
                          ],
                        ),
                ),
                DashboardSection(
                  title: 'NCR / register temuan',
                  child: findingsValue.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => Text(
                      'Gagal memuat temuan: $error',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AimsColors.nonComply,
                      ),
                    ),
                    data: (items) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DashboardKeyValueList(
                          rows: [
                            (label: 'Total temuan', value: '${items.length}'),
                            (
                              label: 'Terbuka',
                              value: '${openFindings.length}',
                            ),
                            (
                              label: 'Terlambat',
                              value: '${overdueFindings.length}',
                            ),
                            (label: 'Selesai', value: '$closedFindings'),
                          ],
                        ),
                        if (openFindings.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          for (final finding in openFindings.take(8))
                            InkWell(
                              key: Key('capa-summary-finding-${finding.id}'),
                              onTap: () async {
                                await context.push(
                                  '/capa/findings/${finding.id}',
                                );
                                ref.invalidate(capaFindingsProvider);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${finding.findingNo ?? 'Temuan'} · ${finding.title}',
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StatusBadge(status: finding.status),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                _CapaItemList(
                  title: 'CAPA terlambat',
                  emptyText: 'Tidak ada CAPA terlambat.',
                  items: data.overdueItems,
                  keyPrefix: 'capa-summary-overdue',
                  onTap: (capa) async {
                    await context.push('/capa/${capa.id}');
                    ref.invalidate(capaSummaryProvider);
                  },
                ),
                _CapaItemList(
                  title: 'Menunggu verifikasi',
                  emptyText: 'Tidak ada CAPA menunggu verifikasi.',
                  items: data.waitingItems,
                  keyPrefix: 'capa-summary-waiting',
                  onTap: (capa) async {
                    await context.push('/capa/${capa.id}');
                    ref.invalidate(capaSummaryProvider);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CapaItemList extends StatelessWidget {
  const _CapaItemList({
    required this.title,
    required this.emptyText,
    required this.items,
    required this.keyPrefix,
    required this.onTap,
  });

  final String title;
  final String emptyText;
  final List<CapaSummary> items;
  final String keyPrefix;
  final ValueChanged<CapaSummary> onTap;

  @override
  Widget build(BuildContext context) {
    return DashboardSection(
      title: title,
      child: items.isEmpty
          ? Text(
              emptyText,
              style: const TextStyle(fontSize: 13, color: AimsColors.muted),
            )
          : Column(
              children: [
                for (final capa in items.take(8))
                  InkWell(
                    key: Key('$keyPrefix-${capa.id}'),
                    onTap: () => onTap(capa),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${capa.actionNo} · ${capa.title}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                if (capa.dueDate != null)
                                  Text(
                                    'Jatuh tempo ${formatDate(capa.dueDate!)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AimsColors.muted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(status: capa.status),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
