import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models/report_center.dart';
import '../home/module_access.dart';
import 'report_providers.dart';
import 'report_run_controller.dart';
import 'widgets/report_run_sheet.dart';

class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(accessibleModulesProvider);
    final canRead = ref.watch(canReadReportsProvider);

    if (!canRead) {
      return Scaffold(
        appBar: AppBar(title: const Text('Laporan')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses laporan.'),
        ),
      );
    }

    final catalog = ref.watch(reportCatalogProvider);
    return catalog.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Laporan')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Laporan')),
        body: _ErrorState(
          message: '$error'.replaceFirst('AppFailure: ', ''),
          onRetry: () => ref.invalidate(reportCatalogProvider),
        ),
      ),
      data: (items) {
        final reports = reportsForModules(modules, items);
        if (reports.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Laporan')),
            body: const Center(
              child: Text('Belum ada laporan untuk modul ini.'),
            ),
          );
        }

        Future<void> refresh() async {
          ref.invalidate(reportCatalogProvider);
          await ref.read(reportCatalogProvider.future);
        }

        if (modules.length == 1) {
          return Scaffold(
            appBar: AppBar(title: const Text('Laporan')),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    modules.single.reportCategory,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: _ReportList(reports: reports, onRefresh: refresh),
                ),
              ],
            ),
          );
        }

        return DefaultTabController(
          length: modules.length,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Laporan'),
              bottom: TabBar(
                isScrollable: true,
                tabs: [
                  for (final module in modules)
                    Tab(text: module.reportCategory),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                for (final module in modules)
                  _ReportList(
                    reports: reports
                        .where((item) => item.category == module.reportCategory)
                        .toList(growable: false),
                    onRefresh: refresh,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReportList extends ConsumerWidget {
  const _ReportList({required this.reports, required this.onRefresh});

  final List<ReportCatalogItem> reports;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (reports.isEmpty) {
      return const Center(child: Text('Belum ada laporan untuk modul ini.'));
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            decoration: BoxDecoration(
              color: AimsColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AimsColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var index = 0; index < reports.length; index++) ...[
                  if (index > 0) const Divider(height: 1),
                  _ReportRow(
                    report: reports[index],
                    onTap: () {
                      final item = reports[index];
                      if (shouldResetReportRun(
                        ref.read(reportRunControllerProvider(item.type)),
                      )) {
                        ref.invalidate(reportRunControllerProvider(item.type));
                      }
                      showReportRunSheet(
                        context,
                        endpointId: item.endpointId,
                        report: item,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.report, required this.onTap});

  final ReportCatalogItem report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(report.type, style: textTheme.labelSmall),
                  const SizedBox(height: 2),
                  Text(
                    report.title,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 20 / 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, size: 18, color: AimsColors.muted),
          ],
        ),
      ),
    );
  }
}
