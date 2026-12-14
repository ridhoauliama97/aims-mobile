import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/date_format.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/audit_plan.dart';

class PlanFindingCard extends StatelessWidget {
  const PlanFindingCard({super.key, required this.finding, required this.onTap});

  final PlanFindingRef finding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AimsColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      finding.findingNo ?? 'Temuan',
                      style: textTheme.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: finding.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                finding.title,
                style: textTheme.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (finding.dueDate != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Jatuh tempo ${formatDate(finding.dueDate!)}',
                  style: textTheme.bodySmall,
                ),
              ],
              if (finding.correctiveActions.isNotEmpty) ...[
                const Divider(height: 16),
                for (final action in finding.correctiveActions)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${action.actionNo} — ${action.title}',
                            style: textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: action.status),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
