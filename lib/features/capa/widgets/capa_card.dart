import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/date_format.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/capa_summary.dart';

class CapaCard extends StatelessWidget {
  const CapaCard({super.key, required this.capa, required this.onTap});

  final CapaSummary capa;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final due = capa.dueDate == null
        ? 'Jatuh tempo belum ditetapkan'
        : formatDate(capa.dueDate!);

    return InkWell(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3, color: statusColor(capa.status)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            capa.actionNo,
                            style: textTheme.labelSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: capa.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      capa.title,
                      style: textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_sourceLabel(capa.sourceModule) case final source?) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Sumber: $source · Temuan: ${capa.findingStatus == null ? '-' : statusLabel(capa.findingStatus!)}',
                        style: textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (capa.auditPlanNo != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${capa.auditPlanNo} · ${capa.auditPlanStatus == null ? '-' : statusLabel(capa.auditPlanStatus!)}',
                        style: textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.event_outlined,
                          size: 15,
                          color: AimsColors.muted,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            due,
                            style: textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String? _sourceLabel(String? module) => switch (module) {
  'audit' => 'Audit',
  '5s' => '5S',
  'p3' => 'P3',
  'manual' => 'Manual',
  _ => null,
};
