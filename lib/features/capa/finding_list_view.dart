import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/finding.dart';
import '../session/session_controller.dart';

final findingListProvider = FutureProvider.autoDispose<List<Finding>>((
  ref,
) async {
  final profile = ref.watch(currentUserProfileProvider);
  final repository = ref.watch(findingRepositoryProvider);
  if (profile == null) {
    return const [];
  }
  if (profile.roles.contains('FINDING_OWNER')) {
    return repository.myFindings();
  }
  return (await repository.list()).items;
});

class FindingListView extends ConsumerWidget {
  const FindingListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(findingListProvider);

    Future<void> refresh() async {
      ref.invalidate(findingListProvider);
      await ref.read(findingListProvider.future);
    }

    return AsyncView<List<Finding>>(
      value: value,
      onRetry: () => ref.invalidate(findingListProvider),
      builder: (findings) {
        if (findings.isEmpty) {
          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 96),
              children: [
                const Icon(
                  Icons.report_gmailerrorred_outlined,
                  size: 40,
                  color: AimsColors.muted,
                ),
                const SizedBox(height: 12),
                Text(
                  'Belum ada temuan untuk Anda.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tarik ke bawah untuk memuat ulang.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AimsColors.muted),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: findings.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final finding = findings[index];
              return Container(
                decoration: BoxDecoration(
                  color: AimsColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AimsColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () =>
                      context.push('/capa/findings/${finding.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                finding.findingNo ?? 'Temuan',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ),
                            StatusBadge(status: finding.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          finding.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (finding.dueDate != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.event_outlined,
                                size: 14,
                                color: AimsColors.muted,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Jatuh tempo ${formatDate(finding.dueDate!)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
