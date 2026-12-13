import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/home_dashboard.dart';
import '../home_last_task.dart';
import '../module_access.dart';

class HomeLastTaskCard extends StatelessWidget {
  const HomeLastTaskCard({
    super.key,
    required this.snapshots,
    required this.previousDay,
  });

  final List<HomeModuleSnapshot> snapshots;
  final DateTime previousDay;

  @override
  Widget build(BuildContext context) {
    final tasks = [for (final snapshot in snapshots) ...snapshot.tasks];
    final task = latestTaskOn(tasks, previousDay);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'TUGAS TERAKHIR · ${_dayLabel(previousDay)}',
          style: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: AimsColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        if (task == null)
          const Text(
            'Tidak ada pembaruan di hari kerja sebelumnya.',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 12,
              color: AimsColors.muted,
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  task.module.label,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AimsColors.muted,
                  ),
                ),
              ),
              StatusBadge(status: task.status),
              const SizedBox(width: 8),
              Text(
                _time(task.updatedAt),
                style: const TextStyle(
                  fontFamily: 'IBM Plex Mono',
                  fontSize: 11,
                  color: AimsColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            task.title,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AimsColors.ink,
            ),
          ),
        ],
      ],
    );
  }
}

const _weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _dayLabel(DateTime day) =>
    '${_weekdays[day.weekday - 1]}, ${day.day} ${_months[day.month - 1]}';

String _time(DateTime? value) {
  final local = value?.toLocal();
  if (local == null) {
    return '';
  }
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour.$minute';
}
