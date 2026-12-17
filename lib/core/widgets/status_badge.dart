import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

const _labels = {
  'draft': 'Draft',
  'active': 'Aktif',
  'inactive': 'Nonaktif',
  'open': 'Terbuka',
  'assigned': 'Ditugaskan',
  'root_cause_analysis': 'Analisis Akar Masalah',
  'action_planned': 'Rencana Tindakan',
  'implementation': 'Implementasi',
  'waiting_verification': 'Menunggu Verifikasi',
  'submitted_for_verification': 'Menunggu Verifikasi',
  'rejected': 'Ditolak',
  'verified': 'Terverifikasi',
  'reopened': 'Dibuka Ulang',
  'planned': 'Direncanakan',
  'scheduled': 'Dijadwalkan',
  'rescheduled': 'Dijadwal ulang',
  'in_progress': 'Berjalan',
  'assessment': 'Penilaian',
  'score_calculation': 'Hitung Skor',
  'submitted': 'Diajukan',
  'verification': 'Verifikasi',
  'completed': 'Selesai',
  'gap_evaluated': 'Evaluasi Gap',
  'closed': 'Ditutup',
  'cancelled': 'Dibatalkan',
};

String statusLabel(String status) => _labels[status] ?? status;

String effectivenessLabel(String? value) => switch (value) {
  'effective' => 'Efektif',
  'partially_effective' => 'Cukup efektif',
  'ineffective' => 'Tidak efektif',
  null => '-',
  _ => value,
};

Color statusColor(String status) {
  switch (status) {
    case 'in_progress':
    case 'assessment':
    case 'root_cause_analysis':
    case 'action_planned':
    case 'implementation':
      return AimsColors.blue;
    case 'submitted':
    case 'submitted_for_verification':
    case 'verification':
    case 'score_calculation':
      return AimsColors.pending;
    case 'completed':
    case 'gap_evaluated':
    case 'active':
      return AimsColors.comply;
    case 'closed':
      return AimsColors.nonComply;
    case 'inactive':
      return AimsColors.muted;
    case 'rejected':
      return AimsColors.nonComply;
    case 'cancelled':
      return AimsColors.muted;
    case 'open':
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
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: const Key('status-dot'),
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            statusLabel(status),
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
