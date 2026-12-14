import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../data/models/home_dashboard.dart';
import '../home_status.dart';
import '../module_access.dart';

class HomeStatusChart extends StatelessWidget {
  const HomeStatusChart({super.key, required this.snapshots, this.onRetry});

  final List<HomeModuleSnapshot> snapshots;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Status pekerjaan',
          style: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AimsColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        const _Legend(),
        const SizedBox(height: 12),
        for (var index = 0; index < snapshots.length; index++) ...[
          if (index > 0) const SizedBox(height: 10),
          _ModuleBar(snapshot: snapshots[index], onRetry: onRetry),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    const entries = [
      ('Selesai', AimsColors.comply),
      ('Berjalan', AimsColors.blue),
      ('Menunggu', AimsColors.pending),
      ('Lainnya', AimsColors.muted),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final entry in entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: entry.$2,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  entry.$1,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 11,
                    color: AimsColors.muted,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _ModuleBar extends StatelessWidget {
  const _ModuleBar({required this.snapshot, this.onRetry});

  final HomeModuleSnapshot snapshot;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final counts = countsFor(snapshot.tasks);
    return Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(
            snapshot.module.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AimsColors.ink,
            ),
          ),
        ),
        Expanded(
          child: snapshot.error != null
              ? Container(
                  height: 8,
                  decoration: BoxDecoration(
                    border: Border.all(color: AimsColors.border),
                    borderRadius: BorderRadius.circular(4),
                  ),
                )
              : _Bar(counts: counts),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 24,
          child: Text(
            snapshot.error != null ? '—' : '${counts.total}',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: 'IBM Plex Mono',
              fontSize: 11,
              color: AimsColors.muted,
            ),
          ),
        ),
        if (snapshot.error != null && onRetry != null)
          IconButton(
            tooltip: 'Coba lagi',
            onPressed: onRetry,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.refresh,
              size: 14,
              color: AimsColors.muted,
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.counts});

  final HomeStatusCounts counts;

  @override
  Widget build(BuildContext context) {
    if (counts.total == 0) {
      return Container(
        height: 8,
        decoration: BoxDecoration(
          color: AimsColors.border,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (counts.done > 0)
              Expanded(
                flex: counts.done,
                child: const ColoredBox(color: AimsColors.comply),
              ),
            if (counts.active > 0)
              Expanded(
                flex: counts.active,
                child: const ColoredBox(color: AimsColors.blue),
              ),
            if (counts.waiting > 0)
              Expanded(
                flex: counts.waiting,
                child: const ColoredBox(color: AimsColors.pending),
              ),
            if (counts.other > 0)
              Expanded(
                flex: counts.other,
                child: ColoredBox(
                  color: AimsColors.muted.withValues(alpha: 0.35),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
