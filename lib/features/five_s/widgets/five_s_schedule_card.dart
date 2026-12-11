import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/date_format.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/five_s_schedule.dart';

class FiveSScheduleCard extends StatelessWidget {
  const FiveSScheduleCard({
    super.key,
    required this.schedule,
    required this.areaLabel,
    required this.onTap,
  });

  final FiveSScheduleSummary schedule;
  final String areaLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final date = schedule.scheduledStart == null
        ? 'Jadwal belum ditetapkan'
        : formatDate(schedule.scheduledStart!);

    return InkWell(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: statusColor(schedule.status)),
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
                            areaLabel,
                            style: textTheme.labelSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: schedule.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      schedule.title ?? 'Patroli 5S',
                      style: textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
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
                            date,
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
