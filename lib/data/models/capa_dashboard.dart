import 'capa_summary.dart';

const _capaTerminalStatuses = {'closed', 'cancelled'};
const _capaWaitingStatuses = {'submitted_for_verification', 'verification'};
const _agingLabels = ['0-7', '8-14', '15-30', '>30', 'Tanpa tanggal'];

class CapaDashboardData {
  const CapaDashboardData({
    required this.total,
    required this.active,
    required this.overdue,
    required this.dueSoon,
    required this.waitingVerification,
    required this.closed,
    required this.statusCounts,
    required this.agingBuckets,
    required this.sourceCounts,
    required this.overdueItems,
    required this.waitingItems,
  });

  factory CapaDashboardData.fromCapas(
    List<CapaSummary> capas, {
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final soon = today.add(const Duration(days: 7));
    final statusCounts = <String, int>{};
    final aging = <String, int>{for (final label in _agingLabels) label: 0};
    final sources = <String, int>{};
    final overdueItems = <CapaSummary>[];
    final waitingItems = <CapaSummary>[];
    var active = 0;
    var closed = 0;

    for (final capa in capas) {
      statusCounts[capa.status] = (statusCounts[capa.status] ?? 0) + 1;
      final source = (capa.sourceModule?.trim().isNotEmpty ?? false)
          ? capa.sourceModule!.trim()
          : 'lainnya';
      sources[source] = (sources[source] ?? 0) + 1;

      if (_capaTerminalStatuses.contains(capa.status)) {
        if (capa.status == 'closed') {
          closed += 1;
        }
        continue;
      }
      active += 1;

      final due = capa.dueDate;
      if (due != null) {
        final day = DateTime(due.year, due.month, due.day);
        if (day.isBefore(today)) {
          overdueItems.add(capa);
        }
      }
      if (_capaWaitingStatuses.contains(capa.status)) {
        waitingItems.add(capa);
      }

      final anchor = capa.plannedStart ?? capa.dueDate;
      if (anchor == null) {
        aging['Tanpa tanggal'] = (aging['Tanpa tanggal'] ?? 0) + 1;
      } else {
        final day = DateTime(anchor.year, anchor.month, anchor.day);
        final days = today.difference(day).inDays.clamp(0, 100000);
        final bucket = days <= 7
            ? '0-7'
            : days <= 14
            ? '8-14'
            : days <= 30
            ? '15-30'
            : '>30';
        aging[bucket] = (aging[bucket] ?? 0) + 1;
      }
    }

    overdueItems.sort(
      (a, b) => (a.dueDate ?? today).compareTo(b.dueDate ?? today),
    );
    waitingItems.sort(
      (a, b) => (a.dueDate ?? today).compareTo(b.dueDate ?? today),
    );

    var dueSoon = 0;
    for (final capa in capas) {
      if (_capaTerminalStatuses.contains(capa.status)) {
        continue;
      }
      final due = capa.dueDate;
      if (due == null) {
        continue;
      }
      final day = DateTime(due.year, due.month, due.day);
      if (!day.isBefore(today) && !day.isAfter(soon)) {
        dueSoon += 1;
      }
    }

    return CapaDashboardData(
      total: capas.length,
      active: active,
      overdue: overdueItems.length,
      dueSoon: dueSoon,
      waitingVerification: waitingItems.length,
      closed: closed,
      statusCounts: Map.unmodifiable(statusCounts),
      agingBuckets: Map.unmodifiable(aging),
      sourceCounts: Map.unmodifiable(sources),
      overdueItems: List.unmodifiable(overdueItems),
      waitingItems: List.unmodifiable(waitingItems),
    );
  }

  final int total;
  final int active;
  final int overdue;
  final int dueSoon;
  final int waitingVerification;
  final int closed;
  final Map<String, int> statusCounts;
  final Map<String, int> agingBuckets;
  final Map<String, int> sourceCounts;
  final List<CapaSummary> overdueItems;
  final List<CapaSummary> waitingItems;
}
