import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/home_work.dart';
import '../home/home_providers.dart';

class ApprovalCenterScreen extends ConsumerWidget {
  const ApprovalCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(homeWorkProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pusat Persetujuan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(homeWorkProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<HomeWork>(
        value: value,
        onRetry: () => ref.invalidate(homeWorkProvider),
        builder: (work) {
          final items = work.approvals.items;
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(homeWorkProvider);
              try {
                await ref.read(homeWorkProvider.future);
              } catch (_) {
                // Rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${work.approvals.total} menunggu keputusan',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Text(
                      'Tidak ada persetujuan menunggu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AimsColors.muted),
                    ),
                  )
                else
                  for (final item in items)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        key: Key('approval-${item.id}'),
                        leading: const Icon(
                          Icons.fact_check_outlined,
                          color: AimsColors.navy,
                        ),
                        title: Text(
                          item.code.isEmpty
                              ? item.title
                              : '${item.code} · ${item.title}',
                        ),
                        subtitle: item.requesterName == null
                            ? null
                            : Text('Pemohon: ${item.requesterName}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          final route = item.route;
                          if (route != null) {
                            context.push(route);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Buka transaksi ini di web AIMS.'),
                              ),
                            );
                          }
                        },
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
