import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/mobile_page_header.dart';
import '../../core/widgets/scrollable_page.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/sticky_action_bar.dart';
import '../../data/models/finding_detail.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

final _findingDetailProvider =
    FutureProvider.autoDispose.family<FindingDetail, String>(
      (ref, id) => ref.watch(findingRepositoryProvider).detail(id),
    );

class FindingDetailScreen extends ConsumerWidget {
  const FindingDetailScreen({super.key, required this.findingId});

  final String findingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_findingDetailProvider(findingId));
    final profile = ref.watch(currentUserProfileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Temuan')),
      body: AsyncView<FindingDetail>(
        value: value,
        onRetry: () => ref.invalidate(_findingDetailProvider(findingId)),
        builder: (detail) {
          final canCreate =
              profile != null &&
              can(profile, 'corrective_actions:create') &&
              detail.canAddCapa;
          return Column(
            children: [
              Expanded(
                child: ScrollablePage(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MobilePageHeader(
                        eyebrow: detail.summary.findingNo ?? 'TEMUAN',
                        title: detail.summary.title,
                        description:
                            'Sumber: ${detail.summary.sourceModule ?? 'manual'}',
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                StatusBadge(status: detail.summary.status),
                                if (detail.summary.dueDate != null) ...[
                                  const SizedBox(width: 10),
                                  const Icon(
                                    Icons.event_outlined,
                                    size: 14,
                                    color: AimsColors.muted,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Jatuh tempo ${formatDate(detail.summary.dueDate!)}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (detail.description != null)
                              _Block(
                                label: 'Deskripsi',
                                value: detail.description!,
                              ),
                            if (detail.conditionFound != null)
                              _Block(
                                label: 'Kondisi ditemukan',
                                value: detail.conditionFound!,
                              ),
                            if (detail.criteria != null)
                              _Block(
                                label: 'Kriteria',
                                value: detail.criteria!,
                              ),
                            if (detail.causeSummary != null)
                              _Block(
                                label: 'Penyebab',
                                value: detail.causeSummary!,
                              ),
                            if (detail.impact != null)
                              _Block(label: 'Dampak', value: detail.impact!),
                            if (detail.recommendation != null)
                              _Block(
                                label: 'Rekomendasi',
                                value: detail.recommendation!,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (canCreate)
                StickyActionBar(
                  child: FilledButton.icon(
                    onPressed: () => context.push(
                      '/capa/findings/$findingId/capa/new',
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Buat CAPA'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AimsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
