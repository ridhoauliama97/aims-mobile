import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../data/models/executive_summary.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class ExecutiveDashboardScreen extends ConsumerStatefulWidget {
  const ExecutiveDashboardScreen({super.key});

  @override
  ConsumerState<ExecutiveDashboardScreen> createState() =>
      _ExecutiveDashboardScreenState();
}

class _ExecutiveDashboardScreenState
    extends ConsumerState<ExecutiveDashboardScreen> {
  int _year = DateTime.now().year;
  bool _exporting = false;

  Future<void> _exportPdf() async {
    if (_exporting) {
      return;
    }
    setState(() => _exporting = true);
    try {
      final bytes = await ref
          .read(executiveRepositoryProvider)
          .pdf(
            periodStart: '$_year-01-01',
            periodEnd: '$_year-12-31',
          );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/ringkasan-eksekutif-$_year.pdf');
      await file.writeAsBytes(bytes, flush: true);
      final opened = await OpenFilex.open(file.path);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            opened.type == ResultType.done
                ? 'PDF ringkasan eksekutif dibuka.'
                : 'PDF tersimpan di ${file.path}',
          ),
        ),
      );
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text(failure.message),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text('Gagal mengunduh PDF ringkasan eksekutif.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    if (profile != null && !can(profile, 'reports:read')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dashboard Eksekutif')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses dashboard eksekutif.'),
        ),
      );
    }
    final value = ref.watch(executiveSummaryProvider(_year));
    final currentYear = DateTime.now().year;
    final years = [
      for (var year = currentYear; year >= currentYear - 4; year--) year,
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Eksekutif'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(executiveSummaryProvider(_year)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<ExecutiveSummary>(
        value: value,
        onRetry: () => ref.invalidate(executiveSummaryProvider(_year)),
        builder: (data) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(executiveSummaryProvider(_year));
              try {
                await ref.read(executiveSummaryProvider(_year).future);
              } catch (_) {
                // Rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Row(
                  children: [
                    const Text('Tahun'),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      key: const Key('executive-year'),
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
                if (data.periodStart.isNotEmpty || data.periodEnd.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 10),
                    child: Text(
                      'Periode ${data.periodStart} – ${data.periodEnd}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                MetricGrid(
                  items: [
                    DashboardMetric(
                      label: 'Temuan terbuka',
                      value: '${data.openFindings}',
                      hint: 'dari ${data.totalFindings} temuan',
                    ),
                    DashboardMetric(
                      label: 'CAPA terbuka',
                      value: '${data.openCorrectiveActions}',
                      hint: 'dari ${data.totalCorrectiveActions} CAPA',
                    ),
                    DashboardMetric(
                      label: 'Rencana audit',
                      value: '${data.totalAudits}',
                    ),
                    DashboardMetric(
                      label: 'Penilaian P3',
                      value: '${data.totalP3}',
                    ),
                    DashboardMetric(
                      label: 'Hasil KPI',
                      value: '${data.totalKpiResults}',
                      hint: '${data.openAlerts} alert terbuka',
                    ),
                    DashboardMetric(
                      label: 'Risiko',
                      value: '${data.totalRisks}',
                      hint: '${data.overdueTreatments} treatment terlambat',
                    ),
                    DashboardMetric(
                      label: 'Dokumen published',
                      value: '${data.totalDocuments}',
                    ),
                    DashboardMetric(
                      label: 'Management review',
                      value: '${data.totalReviews}',
                      hint: '${data.overdueActions} aksi terlambat',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('executive-export-pdf'),
                  onPressed: _exporting ? null : _exportPdf,
                  icon: _exporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Unduh / cetak PDF ringkasan'),
                ),
                const SizedBox(height: 8),
                _SummarySection(title: 'Temuan (NCR)', counts: data.findings),
                _SummarySection(title: 'CAPA', counts: data.correctiveActions),
                _SummarySection(title: 'Audit Internal', counts: data.audits),
                _SummarySection(title: '5S', counts: data.fiveS),
                _SummarySection(title: 'P3', counts: data.p3),
                _SummarySection(title: 'Kaizen', counts: data.kaizen),
                _SummarySection(title: 'Dokumen', counts: data.documents),
                _SummarySection(
                  title: 'KPI (status review)',
                  counts: data.kpiReviewStatus,
                  extra: 'Alert terbuka: ${data.openAlerts}',
                ),
                _SummarySection(
                  title: 'Risiko',
                  counts: data.risksByStatus,
                  extra:
                      'Treatment terlambat: ${data.overdueTreatments}',
                ),
                _SummarySection(
                  title: 'Management review',
                  counts: data.managementReviews,
                  extra: 'Aksi terlambat: ${data.overdueActions}',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.title,
    required this.counts,
    this.extra,
  });

  final String title;
  final Map<String, int> counts;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    if (counts.isEmpty && (extra == null || extra!.isEmpty)) {
      return const SizedBox.shrink();
    }
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return DashboardSection(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (entries.isNotEmpty)
            DashboardKeyValueList(
              rows: [
                for (final entry in entries)
                  (label: entry.key, value: '${entry.value}'),
              ],
            ),
          if (extra != null && extra!.isNotEmpty) ...[
            if (entries.isNotEmpty) const SizedBox(height: 6),
            Text(
              extra!,
              style: const TextStyle(fontSize: 12, color: AimsColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}
