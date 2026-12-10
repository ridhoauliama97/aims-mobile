import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'checklist_controller.dart';
import 'widgets/checklist_item_tile.dart';

class ChecklistScreen extends ConsumerStatefulWidget {
  const ChecklistScreen({super.key, required this.executionId});

  final String executionId;

  @override
  ConsumerState<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends ConsumerState<ChecklistScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(syncControllerProvider.notifier).syncNow();
      await ref.read(checklistControllerProvider(widget.executionId).notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(checklistControllerProvider(widget.executionId));
    final sync = ref.watch(syncControllerProvider);
    final title = value.value?.execution.plan.title ?? 'Checklist';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          const SyncBanner(),
          Expanded(
            child: AsyncView<ChecklistState>(
        value: value,
        onRetry: () =>
            ref.read(checklistControllerProvider(widget.executionId).notifier).refresh(),
        builder: (state) {
          Future<void> refresh() async {
            await ref.read(syncControllerProvider.notifier).syncNow();
            await ref.read(checklistControllerProvider(widget.executionId).notifier).refresh();
          }
          final children = <Widget>[
            if (state.refreshError != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AimsColors.pending.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off_outlined, size: 16, color: AimsColors.pending),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Menampilkan data tersimpan. ${state.refreshError!.message}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        '${state.answered}/${state.total} terjawab',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      Text(
                        '${(state.progress * 100).round()}%',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: state.progress,
                      minHeight: 6,
                      backgroundColor: AimsColors.border,
                      color: AimsColors.blue,
                    ),
                  ),
                ],
              ),
            ),
            if (state.total == 0)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Checklist tidak memiliki item.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AimsColors.muted),
                ),
              )
            else
              for (final section in state.sections) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                  child: Text(
                    section.title ?? 'Lainnya',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final item in section.items)
                  ChecklistItemTile(
                    item: item,
                    pending: sync.pendingItemIds.contains(item.id),
                    onTap: () => context.push(
                      '/executions/${widget.executionId}/items/${item.id}',
                    ),
                  ),
              ],
            const SizedBox(height: 24),
          ];

          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: children,
            ),
          );
        },
      ),
    ),
  ],
),
);
  }
}
