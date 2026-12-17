import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/home_work.dart';
import '../../data/models/search.dart';

class GlobalSearchScreen extends ConsumerStatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  ConsumerState<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends ConsumerState<GlobalSearchScreen> {
  final _query = TextEditingController();
  String _submitted = '';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _search() {
    final value = _query.text.trim();
    setState(() => _submitted = value);
  }

  @override
  Widget build(BuildContext context) {
    final query = _submitted;
    return Scaffold(
      appBar: AppBar(title: const Text('Pencarian Global')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              key: const Key('global-search-field'),
              controller: _query,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Cari temuan, CAPA, audit, dokumen, karyawan...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  key: const Key('global-search-submit'),
                  tooltip: 'Cari',
                  onPressed: _search,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
          ),
          Expanded(
            child: query.length < 2
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Ketik minimal 2 karakter lalu tekan cari.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AimsColors.muted),
                      ),
                    ),
                  )
                : AsyncView<List<AppSearchGroup>>(
                    value: ref.watch(searchQueryProvider(query)),
                    onRetry: () => ref.invalidate(searchQueryProvider(query)),
                    builder: (groups) {
                      if (groups.isEmpty) {
                        return const Center(
                          child: Text(
                            'Tidak ada hasil.',
                            style: TextStyle(color: AimsColors.muted),
                          ),
                        );
                      }
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                        children: [
                          for (final group in groups)
                            Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  10,
                                  14,
                                  10,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      group.label,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    for (final hit in group.hits)
                                      ListTile(
                                        key: Key('search-hit-${hit.id}'),
                                        contentPadding: EdgeInsets.zero,
                                        dense: true,
                                        title: Text(hit.title),
                                        subtitle: hit.code.isEmpty
                                            ? null
                                            : Text(hit.code),
                                        trailing: const Icon(
                                          Icons.chevron_right,
                                          size: 18,
                                        ),
                                        onTap: () {
                                          final route = routeForWebHref(
                                            hit.href,
                                          );
                                          if (route != null) {
                                            context.push(route);
                                          } else {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Buka di web AIMS: ${hit.href}',
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
