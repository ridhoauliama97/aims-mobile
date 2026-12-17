import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/checklist_template.dart';
import '../session/session_controller.dart';
import 'checklist_access.dart';

class ChecklistTemplatesScreen extends ConsumerStatefulWidget {
  const ChecklistTemplatesScreen({super.key});

  @override
  ConsumerState<ChecklistTemplatesScreen> createState() =>
      _ChecklistTemplatesScreenState();
}

class _ChecklistTemplatesScreenState
    extends ConsumerState<ChecklistTemplatesScreen> {
  bool _creating = false;

  Future<void> _createTemplate() async {
    if (_creating) {
      return;
    }
    final profile = ref.read(currentUserProfileProvider);
    if (profile == null || !canCreateChecklists(profile)) {
      return;
    }
    final draft = await showModalBottomSheet<
      ({String code, String name, String description})
    >(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) => const _CreateTemplateSheet(),
    );
    if (draft == null || !mounted) {
      return;
    }
    setState(() => _creating = true);
    try {
      final id = await ref
          .read(auditChecklistRepositoryProvider)
          .createTemplate(
            code: draft.code,
            name: draft.name,
            description: draft.description.isEmpty ? null : draft.description,
          );
      if (!mounted) {
        return;
      }
      ref.invalidate(checklistAdminTemplatesProvider);
      ref.invalidate(checklistTemplatesProvider);
      await context.push('/audits/checklists/$id');
      if (mounted) {
        ref.invalidate(checklistAdminTemplatesProvider);
        ref.invalidate(checklistTemplatesProvider);
      }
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
            content: Text('Terjadi kesalahan. Coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(checklistAdminTemplatesProvider);
    final profile = ref.watch(currentUserProfileProvider);
    final canCreate = profile != null && canCreateChecklists(profile);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Template Checklist'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(checklistAdminTemplatesProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              key: const Key('checklist-new-template'),
              onPressed: _creating ? null : _createTemplate,
              icon: _creating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add),
              label: const Text('Template baru'),
            )
          : null,
      body: AsyncView<List<ChecklistTemplate>>(
        value: value,
        onRetry: () => ref.invalidate(checklistAdminTemplatesProvider),
        builder: (templates) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(checklistAdminTemplatesProvider);
              await ref.read(checklistAdminTemplatesProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                if (templates.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 64),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.fact_check_outlined,
                          size: 40,
                          color: AimsColors.muted,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Belum ada template checklist.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          canCreate
                              ? 'Tap "Template baru" untuk membuat template.'
                              : 'Minta admin atau manager membuat template.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final template in templates)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          key: Key('checklist-template-${template.id}'),
                          leading: const Icon(
                            Icons.fact_check_outlined,
                            color: AimsColors.navy,
                          ),
                          title: Text(
                            template.name.isEmpty
                                ? template.code
                                : template.name,
                          ),
                          subtitle: Text(
                            '${template.code} · ${template.currentVersionId == null ? 'Belum published' : 'Published tersedia'}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await context.push(
                              '/audits/checklists/${template.id}',
                            );
                            ref.invalidate(checklistAdminTemplatesProvider);
                            ref.invalidate(checklistTemplatesProvider);
                          },
                        ),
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

class _CreateTemplateSheet extends StatefulWidget {
  const _CreateTemplateSheet();

  @override
  State<_CreateTemplateSheet> createState() => _CreateTemplateSheetState();
}

class _CreateTemplateSheetState extends State<_CreateTemplateSheet> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _description = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _code.text.trim();
    final name = _name.text.trim();
    if (code.isEmpty || name.isEmpty) {
      setState(() => _error = 'Kode dan nama wajib diisi.');
      return;
    }
    Navigator.of(context).pop((
      code: code,
      name: name,
      description: _description.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Template baru',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Versi draft v1 dibuat otomatis. Tambah bagian & pertanyaan lalu publikasikan.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('checklist-template-code'),
                controller: _code,
                autofocus: true,
                maxLength: 50,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Kode',
                  hintText: 'Mis. CHK-PRODUKSI-2027',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('checklist-template-name'),
                controller: _name,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  hintText: 'Mis. Checklist Audit Produksi 2027',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('checklist-template-description'),
                controller: _description,
                maxLines: 3,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AimsColors.nonComply,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('checklist-template-submit'),
                onPressed: _submit,
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
