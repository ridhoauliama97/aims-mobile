import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../data/models/audit_execution.dart';
import 'response_rail.dart';

class ChecklistItemTile extends StatelessWidget {
  const ChecklistItemTile({
    super.key,
    required this.item,
    required this.onTap,
    this.pending = false,
  });

  final AuditExecutionItem item;
  final VoidCallback onTap;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponseRail(response: item.response?.response, pending: pending),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(item.itemNo ?? '-', style: textTheme.labelSmall),
                        const Spacer(),
                        if (item.evidenceCount > 0) ...[
                          const Icon(
                            Icons.photo_outlined,
                            size: 15,
                            color: AimsColors.muted,
                          ),
                          const SizedBox(width: 3),
                          Text('${item.evidenceCount}', style: textTheme.labelSmall),
                          const SizedBox(width: 8),
                        ],
                        if (pending)
                          const Icon(
                            Icons.cloud_upload_outlined,
                            size: 16,
                            color: AimsColors.pending,
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.questionText,
                      style: textTheme.bodyMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.finding != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.flag_outlined,
                              size: 14,
                              color: AimsColors.nonComply,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Temuan ${item.finding!.findingNo ?? ''}',
                              style: const TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AimsColors.nonComply,
                              ),
                            ),
                          ],
                        ),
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
