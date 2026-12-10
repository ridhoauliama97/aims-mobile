import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

const _labels = {
  'draft': 'Draft',
  'planned': 'Direncanakan',
  'scheduled': 'Dijadwalkan',
  'rescheduled': 'Dijadwal ulang',
  'in_progress': 'Berjalan',
  'submitted': 'Diajukan',
  'verification': 'Verifikasi',
  'completed': 'Selesai',
  'closed': 'Ditutup',
  'cancelled': 'Dibatalkan',
};

String statusLabel(String status) => _labels[status] ?? status;

Color statusColor(String status) {
  switch (status) {
    case 'in_progress':
      return AimsColors.blue;
    case 'submitted':
    case 'verification':
      return AimsColors.pending;
    case 'completed':
    case 'closed':
      return AimsColors.comply;
    case 'cancelled':
      return AimsColors.muted;
    case 'planned':
    case 'scheduled':
    case 'rescheduled':
      return AimsColors.navy;
    default:
      return AimsColors.slate;
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        statusLabel(status),
        style: TextStyle(
          fontFamily: 'Barlow',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
