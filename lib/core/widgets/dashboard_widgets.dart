import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class DashboardMetric {
  const DashboardMetric({
    required this.label,
    required this.value,
    this.hint,
  });

  final String label;
  final String value;
  final String? hint;
}

class MetricGrid extends StatelessWidget {
  const MetricGrid({super.key, required this.items});

  final List<DashboardMetric> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final item in items)
              SizedBox(width: width, child: _MetricTile(item: item)),
          ],
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.item});

  final DashboardMetric item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AimsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.label,
            style: textTheme.labelSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            item.value,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AimsColors.ink,
            ),
          ),
          if (item.hint != null && item.hint!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              item.hint!,
              style: const TextStyle(fontSize: 11, color: AimsColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class DashboardSection extends StatelessWidget {
  const DashboardSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class DashboardKeyValueList extends StatelessWidget {
  const DashboardKeyValueList({super.key, required this.rows});

  final List<({String label, String value})> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < rows.length; index++) ...[
          if (index > 0) const Divider(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  rows[index].label,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                rows[index].value,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class DashboardStatusCounts extends StatelessWidget {
  const DashboardStatusCounts({
    super.key,
    required this.counts,
    required this.labels,
    this.order = const [],
    this.emptyText = 'Belum ada data.',
  });

  final Map<String, int> counts;
  final Map<String, String> labels;
  final List<String> order;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final keys = <String>[
      for (final key in order)
        if ((counts[key] ?? 0) > 0) key,
      for (final key in counts.keys)
        if (!order.contains(key) && (counts[key] ?? 0) > 0) key,
    ];
    if (keys.isEmpty) {
      return Text(
        emptyText,
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    return DashboardKeyValueList(
      rows: [
        for (final key in keys)
          (label: labels[key] ?? key, value: '${counts[key] ?? 0}'),
      ],
    );
  }
}
