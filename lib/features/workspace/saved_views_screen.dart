import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/home_work.dart';
import '../../data/models/workspace.dart';

const _scopeLabels = <String, String>{
  'findings': 'Temuan',
  'corrective_actions': 'CAPA',
  'audit_plans': 'Rencana audit',
  'five_s_schedules': 'Jadwal 5S',
  'p3_schedules': 'Jadwal P3',
  'documents': 'Dokumen',
};

class SavedViewsScreen extends ConsumerWidget {
  const SavedViewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tersimpan & Favorit'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Favorit'),
              Tab(text: 'Tampilan tersimpan'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_FavoritesTab(), _SavedViewsTab()],
        ),
      ),
    );
  }
}

class _FavoritesTab extends ConsumerWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(favoritesProvider);
    return AsyncView<List<WorkspaceFavorite>>(
      value: value,
      onRetry: () => ref.invalidate(favoritesProvider),
      builder: (items) {
        if (items.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada favorit.',
              style: TextStyle(color: AimsColors.muted),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(favoritesProvider);
            try {
              await ref.read(favoritesProvider.future);
            } catch (_) {
              // Rendered by AsyncView.
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              for (final favorite in items)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    key: Key('favorite-${favorite.id}'),
                    title: Text(favorite.title),
                    subtitle: Text(favorite.href),
                    trailing: IconButton(
                      tooltip: 'Hapus favorit',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        try {
                          await ref
                              .read(workspaceRepositoryProvider)
                              .removeFavorite(favorite.href);
                          ref.invalidate(favoritesProvider);
                        } on AppFailure catch (failure) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(failure.message)),
                            );
                          }
                        }
                      },
                    ),
                    onTap: () {
                      final route = routeForWebHref(favorite.href);
                      if (route != null) {
                        context.push(route);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Buka di web AIMS: ${favorite.href}',
                            ),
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
    );
  }
}

class _SavedViewsTab extends ConsumerStatefulWidget {
  const _SavedViewsTab();

  @override
  ConsumerState<_SavedViewsTab> createState() => _SavedViewsTabState();
}

class _SavedViewsTabState extends ConsumerState<_SavedViewsTab> {
  String _scope = 'findings';

  Future<void> _addView() async {
    var name = '';
    var search = '';
    final result = await showDialog<({String name, String search})>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Simpan tampilan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('saved-view-name'),
              onChanged: (value) => name = value,
              decoration: const InputDecoration(labelText: 'Nama tampilan'),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('saved-view-search'),
              onChanged: (value) => search = value,
              decoration: const InputDecoration(labelText: 'Kata kunci'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop((
              name: name.trim(),
              search: search.trim(),
            )),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    if (result.name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama tampilan wajib diisi.')),
      );
      return;
    }
    try {
      await ref
          .read(workspaceRepositoryProvider)
          .saveView(
            scope: _scope,
            name: result.name,
            search: result.search,
          );
      ref.invalidate(savedViewsProvider(_scope));
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text(failure.message),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(savedViewsProvider(_scope));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in _scopeLabels.entries)
              ChoiceChip(
                key: Key('saved-view-scope-${entry.key}'),
                label: Text(entry.value),
                selected: _scope == entry.key,
                onSelected: (_) => setState(() => _scope = entry.key),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            key: const Key('saved-view-add'),
            onPressed: _addView,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Simpan'),
          ),
        ),
        const SizedBox(height: 12),
        value.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                Text(
                  error is AppFailure
                      ? error.message
                      : 'Gagal memuat tampilan tersimpan.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => ref.invalidate(savedViewsProvider(_scope)),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
          data: (views) {
            if (views.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Text(
                  'Belum ada tampilan tersimpan untuk modul ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AimsColors.muted),
                ),
              );
            }
            return Column(
              children: [
                for (final view in views)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      key: Key('saved-view-${view.id}'),
                      title: Text(view.name),
                      subtitle: Text(
                        [
                          if (view.search.isNotEmpty) 'Cari: ${view.search}',
                          if (view.isShared) 'Dibagikan',
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        tooltip: 'Hapus tampilan',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          try {
                            await ref
                                .read(workspaceRepositoryProvider)
                                .deleteSavedView(view.id);
                            ref.invalidate(savedViewsProvider(_scope));
                          } on AppFailure catch (failure) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(failure.message)),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
