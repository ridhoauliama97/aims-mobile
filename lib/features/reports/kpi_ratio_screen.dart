import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../audits/audit_dashboard_screen.dart';
import '../auth/permissions.dart';
import '../capa/capa_summary_screen.dart';
import '../session/session_controller.dart';

class KpiRatioScreen extends ConsumerStatefulWidget {
  const KpiRatioScreen({super.key});

  @override
  ConsumerState<KpiRatioScreen> createState() => _KpiRatioScreenState();
}

class _KpiRatioScreenState extends ConsumerState<KpiRatioScreen> {
  int _year = DateTime.now().year;

  String _percent(num? numerator, num? denominator) {
    if (numerator == null || denominator == null || denominator == 0) {
      return '—';
    }
    return '${(numerator * 100 / denominator).round()}%';
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    if (profile != null && !can(profile, 'reports:read')) {
      return Scaffold(
        appBar: AppBar(title: const Text('KPI & Rasio')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses KPI & rasio.'),
        ),
      );
    }
    final exec = ref.watch(executiveSummaryProvider(_year));
    final canAudit = profile != null && can(profile, 'audit_plans:read');
    final canFiveS =
        profile != null && can(profile, 'five_s_dashboard:read');
    final canP3 = profile != null && can(profile, 'p3_dashboard:read');
    final canCapa =
        profile != null && can(profile, 'corrective_actions:read');
    final canFindings = profile != null && can(profile, 'findings:read');
    final auditValue = canAudit ? ref.watch(auditDashboardProvider) : null;
    final fiveSValue = canFiveS
        ? ref.watch(fiveSDashboardProvider(_year))
        : null;
    final p3Value = canP3 ? ref.watch(p3DashboardProvider(_year)) : null;
    final capaValue = canCapa ? ref.watch(capaSummaryProvider) : null;
    final findingsValue = canFindings ? ref.watch(capaFindingsProvider) : null;
    final currentYear = DateTime.now().year;
    final years = [
      for (var year = currentYear; year >= currentYear - 4; year--) year,
    ];

    String auditRate = '—';
    if (auditValue != null) {
      final summary = auditValue.value;
      if (summary != null) {
        auditRate = summary.completionRate == null
            ? '—'
            : '${(summary.completionRate! * 100).round()}%';
      }
    }
    String? auditCaption;
    if (auditValue?.value != null) {
      final s = auditValue!.value!;
      auditCaption =
          '${s.completedCount} selesai/ditutup dari ${s.totalPlans} rencana, ${s.overduePlans.length} terlambat';
    }

    String capaRate = '—';
    String? capaCaption;
    if (capaValue?.value != null) {
      final d = capaValue!.value!;
      final cancelled = d.statusCounts['cancelled'] ?? 0;
      final denom = d.total - cancelled;
      capaRate = _percent(d.closed, denom);
      capaCaption = '${d.closed} selesai dari $denom CAPA (${d.overdue} terlambat)';
    }

    String ncrRate = '—';
    String? ncrCaption;
    if (findingsValue?.value != null) {
      final items = findingsValue!.value!;
      final cancelled = items.where((f) => f.status == 'cancelled').length;
      final closed = items.where((f) => f.status == 'closed').length;
      final denom = items.length - cancelled;
      ncrRate = _percent(closed, denom);
      ncrCaption = '$closed selesai dari $denom NCR';
    }

    String fiveSScore = '—';
    String? fiveSCaption;
    if (fiveSValue?.value != null) {
      final d = fiveSValue!.value!;
      fiveSScore = d.averageTotalScore == null
          ? '—'
          : d.averageTotalScore!.toStringAsFixed(1);
      fiveSCaption =
          '${d.completedAssessments} penilaian selesai, ${d.gapFindings.open} gap terbuka';
    }

    String p3Score = '—';
    String? p3Caption;
    if (p3Value?.value != null) {
      final d = p3Value!.value!;
      p3Score = d.averageTotalScore == null
          ? '—'
          : d.averageTotalScore!.toStringAsFixed(1);
      p3Caption =
          '${d.completedAssessments} penilaian selesai, ${d.leaderMonitoring.submittedCount}/${d.leaderMonitoring.requiredCount} pemimpin submit';
    }

    final execData = exec.value;
    final metricItems = <DashboardMetric>[
      DashboardMetric(
        label: 'Penyelesaian audit',
        value: auditRate,
        hint: auditCaption ?? 'Tidak tersedia untuk peran ini',
      ),
      DashboardMetric(
        label: 'Penutupan CAPA',
        value: capaRate,
        hint: capaCaption ?? 'Tidak tersedia untuk peran ini',
      ),
      DashboardMetric(
        label: 'Penutupan NCR',
        value: ncrRate,
        hint: ncrCaption ?? 'Tidak tersedia untuk peran ini',
      ),
      DashboardMetric(
        label: 'Rata-rata skor 5S',
        value: fiveSScore,
        hint: fiveSCaption ?? 'Tidak tersedia untuk peran ini',
      ),
      DashboardMetric(
        label: 'Rata-rata skor P3',
        value: p3Score,
        hint: p3Caption ?? 'Tidak tersedia untuk peran ini',
      ),
      DashboardMetric(
        label: 'Hasil KPI',
        value: execData == null ? '…' : '${execData.totalKpiResults}',
        hint: execData == null
            ? 'Memuat ringkasan eksekutif'
            : '${execData.openAlerts} alert terbuka',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('KPI & Rasio'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(executiveSummaryProvider(_year));
              if (canAudit) ref.invalidate(auditDashboardProvider);
              if (canFiveS) ref.invalidate(fiveSDashboardProvider(_year));
              if (canP3) ref.invalidate(p3DashboardProvider(_year));
              if (canCapa) ref.invalidate(capaSummaryProvider);
              if (canFindings) ref.invalidate(capaFindingsProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Row(
            children: [
              const Text('Tahun'),
              const SizedBox(width: 8),
              DropdownButton<int>(
                key: const Key('kpi-ratio-year'),
                value: _year,
                items: [
                  for (final year in years)
                    DropdownMenuItem(value: year, child: Text('$year')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _year = value);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          MetricGrid(items: metricItems),
          const SizedBox(height: 12),
          DashboardSection(
            title: 'Rasio lintas modul (ringkasan eksekutif)',
            child: exec.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ringkasan eksekutif tidak tersedia.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AimsColors.muted,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(executiveSummaryProvider(_year)),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
              data: (d) => DashboardKeyValueList(
                rows: [
                  (
                    label: 'Temuan terbuka',
                    value: '${d.openFindings} / ${d.totalFindings}',
                  ),
                  (
                    label: 'CAPA terbuka',
                    value:
                        '${d.openCorrectiveActions} / ${d.totalCorrectiveActions}',
                  ),
                  (
                    label: 'Rencana audit',
                    value: '${d.totalAudits}',
                  ),
                  (label: 'Penilaian P3', value: '${d.totalP3}'),
                  (
                    label: 'Hasil KPI',
                    value: '${d.totalKpiResults}',
                  ),
                  (
                    label: 'Alert KPI terbuka',
                    value: '${d.openAlerts}',
                  ),
                  (
                    label: 'Treatment risiko terlambat',
                    value: '${d.overdueTreatments}',
                  ),
                  (
                    label: 'Aksi management review terlambat',
                    value: '${d.overdueActions}',
                  ),
                ],
              ),
            ),
          ),
          const DashboardSection(
            title: 'Catatan metodologi',
            child: Text(
              'Rumus: penyelesaian audit = rencana selesai/ditutup ÷ total rencana; penutupan CAPA/NCR = status selesai ÷ total non-dibatalkan; skor 5S/P3 = rata-rata skor penilaian selesai sesuai konfigurasi template. Data KPI mengikuti izin modul masing-masing pengguna.',
              style: TextStyle(fontSize: 12, color: AimsColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
