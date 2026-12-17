import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/sticky_action_bar.dart';
import '../../data/models/checklist_template.dart';
import '../../data/models/lookup_option.dart';
import '../session/session_controller.dart';
import 'checklist_access.dart';

class ChecklistTemplateDetailScreen extends ConsumerStatefulWidget {
  const ChecklistTemplateDetailScreen({super.key, required this.templateId});

  final String templateId;

  @override
  ConsumerState<ChecklistTemplateDetailScreen> createState() =>
      _ChecklistTemplateDetailScreenState();
}

class _ChecklistTemplateDetailScreenState
    extends ConsumerState<ChecklistTemplateDetailScreen> {
  ChecklistTemplateDetail? _detail;
  String? _versionId;
  bool _loading = true;
  bool _busy = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      await _refreshDetail();
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _loadError = failure.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadError = 'Terjadi kesalahan. Coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _refreshDetail({String? versionId}) async {
    final target = versionId ?? _versionId;
    final detail = await ref
        .read(auditChecklistRepositoryProvider)
        .templateDetail(widget.templateId, versionId: target);
    if (!mounted) {
      return;
    }
    setState(() {
      _detail = detail;
      _versionId = detail.selectedVersion?.id ?? target;
    });
  }

  Future<void> _switchVersion(String versionId) async {
    if (_loading || _busy || versionId == _versionId) {
      return;
    }
    setState(() => _loading = true);
    try {
      await _refreshDetail(versionId: versionId);
    } on AppFailure catch (failure) {
      if (mounted) {
        _showError(failure.message);
      }
    } catch (_) {
      if (mounted) {
        _showError('Terjadi kesalahan. Coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AimsColors.nonComply,
        content: Text(message),
      ),
    );
  }

  Future<void> _mutate(
    Future<void> Function() action, {
    required String successMessage,
    bool invalidateTemplates = false,
  }) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    var changed = false;
    try {
      await action();
      changed = true;
      if (invalidateTemplates) {
        ref.invalidate(checklistTemplatesProvider);
        ref.invalidate(checklistAdminTemplatesProvider);
      }
      await _refreshDetail();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } on AppFailure catch (failure) {
      if (mounted) {
        _showError(
          changed
              ? 'Perubahan tersimpan, tetapi gagal memuat ulang: ${failure.message}'
              : failure.message,
        );
      }
    } catch (_) {
      if (mounted) {
        _showError(
          changed
              ? 'Perubahan tersimpan, tetapi gagal memuat ulang.'
              : 'Terjadi kesalahan. Coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _createDraft() async {
    final detail = _detail;
    if (detail == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    var changed = false;
    try {
      final draftId = await ref
          .read(auditChecklistRepositoryProvider)
          .createDraftVersion(detail.id);
      changed = true;
      ref.invalidate(checklistTemplatesProvider);
      ref.invalidate(checklistAdminTemplatesProvider);
      await _refreshDetail(versionId: draftId);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Versi draft dibuat.')),
      );
    } on AppFailure catch (failure) {
      if (mounted) {
        _showError(
          changed
              ? 'Versi draft tersimpan, tetapi gagal memuat ulang: ${failure.message}'
              : failure.message,
        );
      }
    } catch (_) {
      if (mounted) {
        _showError(
          changed
              ? 'Versi draft tersimpan, tetapi gagal memuat ulang.'
              : 'Terjadi kesalahan. Coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<
    ({
      String primary,
      String secondary,
      String? bankId,
      String expectedEvidence,
      String? masterActivityId,
      bool isRequired,
    })?
  >
  _openForm({
    required String title,
    required String primaryLabel,
    String? secondaryLabel,
    required String requiredMessage,
    String? primaryInitial,
    String? secondaryInitial,
    String? expectedEvidenceInitial,
    String? masterActivityIdInitial,
    bool isRequiredInitial = true,
    bool showMetadata = false,
    List<LookupOption> bankOptions = const [],
    List<LookupOption> activityOptions = const [],
  }) {
    return showModalBottomSheet<
      ({
        String primary,
        String secondary,
        String? bankId,
        String expectedEvidence,
        String? masterActivityId,
        bool isRequired,
      })
    >(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) => _ChecklistFormSheet(
        title: title,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
        requiredMessage: requiredMessage,
        primaryInitial: primaryInitial,
        secondaryInitial: secondaryInitial,
        expectedEvidenceInitial: expectedEvidenceInitial,
        masterActivityIdInitial: masterActivityIdInitial,
        isRequiredInitial: isRequiredInitial,
        showMetadata: showMetadata,
        bankOptions: bankOptions,
        activityOptions: activityOptions,
      ),
    );
  }

  Future<void> _addSection() async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    final result = await _openForm(
      title: 'Tambah bagian',
      primaryLabel: 'Judul bagian',
      requiredMessage: 'Judul bagian wajib diisi.',
    );
    if (result == null || !mounted) {
      return;
    }
    final next = version.sections.fold<int>(
      0,
      (max, section) =>
          (section.sequenceNo ?? 0) > max ? section.sequenceNo! : max,
    ) + 1;
    await _mutate(
      () => ref
          .read(auditChecklistRepositoryProvider)
          .createSection(
            versionId: version.id,
            title: result.primary,
            sectionNo: '$next',
            sequenceNo: next,
          ),
      successMessage: 'Bagian ditambahkan.',
    );
  }

  Future<void> _addItem(ChecklistSection section) async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    final result = await _openForm(
      title: 'Tambah pertanyaan',
      primaryLabel: 'Pertanyaan',
      secondaryLabel: 'Panduan (opsional)',
      requiredMessage: 'Pertanyaan wajib diisi.',
      bankOptions: ref.read(auditQuestionBanksProvider).value ?? const [],
    );
    if (result == null || !mounted) {
      return;
    }
    final next = section.items.fold<int>(
      0,
      (max, item) => (item.sequenceNo ?? 0) > max ? item.sequenceNo! : max,
    ) + 1;
    final sectionIndex = version.sections.indexOf(section);
    final prefix = (section.sectionNo?.trim().isNotEmpty ?? false)
        ? section.sectionNo!.trim()
        : '${sectionIndex + 1}';
    await _mutate(
      () => ref
          .read(auditChecklistRepositoryProvider)
          .createItem(
            sectionId: section.id,
            questionText: result.primary,
            itemNo: '$prefix.$next',
            guidance: result.secondary.isEmpty ? null : result.secondary,
            sequenceNo: next,
            questionBankId: result.bankId,
          ),
      successMessage: 'Pertanyaan ditambahkan.',
    );
  }

  Future<void> _editItem(ChecklistItem item) async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    final result = await _openForm(
      title: 'Ubah pertanyaan',
      primaryLabel: 'Pertanyaan',
      secondaryLabel: 'Panduan (opsional)',
      requiredMessage: 'Pertanyaan wajib diisi.',
      primaryInitial: item.questionText,
      secondaryInitial: item.guidance ?? '',
      expectedEvidenceInitial: item.expectedEvidence ?? '',
      masterActivityIdInitial: item.masterActivityId,
      isRequiredInitial: item.isRequired,
      showMetadata: true,
      activityOptions:
          ref.read(masterActivitiesProvider).value ?? const [],
    );
    if (result == null || !mounted) {
      return;
    }
    await _mutate(
      () => ref
          .read(auditChecklistRepositoryProvider)
          .updateItem(
            item.id,
            questionText: result.primary,
            guidance: result.secondary,
            expectedEvidence: result.expectedEvidence,
            isRequired: result.isRequired,
            masterActivityId: result.masterActivityId ?? '',
          ),
      successMessage: 'Pertanyaan diperbarui.',
    );
  }

  Future<void> _addIsoLink(ChecklistItem item) async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    final options = ref.read(isoRequirementsProvider).value ?? const [];
    final linked = {for (final link in item.isoLinks) link.isoRequirementId};
    final available = options
        .where((option) => !linked.contains(option.id))
        .toList(growable: false);
    if (options.isEmpty) {
      _showError('Data persyaratan ISO belum tersedia.');
      return;
    }
    if (available.isEmpty) {
      _showError('Semua persyaratan ISO sudah dikaitkan.');
      return;
    }
    final selected = await showModalBottomSheet<LookupOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text(
              'Kaitkan persyaratan ISO',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            for (final option in available)
              ListTile(
                key: Key('checklist-iso-option-${option.id}'),
                contentPadding: EdgeInsets.zero,
                title: Text(option.label),
                subtitle: option.subtitle == null
                    ? null
                    : Text(option.subtitle!),
                onTap: () => Navigator.of(context).pop(option),
              ),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) {
      return;
    }
    await _mutate(
      () => ref
          .read(auditChecklistRepositoryProvider)
          .addIsoLink(item.id, selected.id),
      successMessage: 'Persyaratan ISO dikaitkan.',
    );
  }

  Future<void> _removeIsoLink(ChecklistIsoLink link) async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    await _mutate(
      () => ref.read(auditChecklistRepositoryProvider).removeIsoLink(link.id),
      successMessage: 'Kaitan ISO dilepas.',
    );
  }

  Future<void> _deleteSection(ChecklistSection section) async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    final confirmed = await _confirm(
      title: 'Hapus bagian?',
      message:
          'Bagian "${section.title}" dan seluruh pertanyaan di dalamnya akan dihapus.',
      confirmLabel: 'Hapus',
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _mutate(
      () => ref
          .read(auditChecklistRepositoryProvider)
          .deleteSection(section.id),
      successMessage: 'Bagian dihapus.',
    );
  }

  Future<void> _deleteItem(ChecklistItem item) async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    final confirmed = await _confirm(
      title: 'Hapus pertanyaan?',
      message: item.questionText,
      confirmLabel: 'Hapus',
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _mutate(
      () => ref.read(auditChecklistRepositoryProvider).deleteItem(item.id),
      successMessage: 'Pertanyaan dihapus.',
    );
  }

  Future<void> _publish() async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    final confirmed = await _confirm(
      title: 'Publikasikan versi draft?',
      message:
          'Versi ini menjadi checklist aktif untuk audit baru. Versi published sebelumnya diarsipkan.',
      confirmLabel: 'Publikasikan',
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _mutate(
      () => ref
          .read(auditChecklistRepositoryProvider)
          .publishVersion(version.id),
      successMessage: 'Versi dipublikasikan.',
      invalidateTemplates: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    final canUpdate = profile != null && canUpdateChecklists(profile);
    final canPublish = profile != null && canPublishChecklists(profile);
    final detail = _detail;
    final selected = detail?.selectedVersion;
    final editable =
        selected != null && selected.isDraft && canUpdate && !_busy;
    final isoOptions = ref.watch(isoRequirementsProvider).value ?? const [];
    ref.watch(masterActivitiesProvider);
    ref.watch(auditQuestionBanksProvider);
    final isoLabels = {
      for (final option in isoOptions) option.id: option.label,
    };

    return Scaffold(
      appBar: AppBar(title: Text(detail?.code ?? 'Template Checklist')),
      body: detail == null && _loading
          ? const Center(child: CircularProgressIndicator())
          : detail == null
          ? _LoadError(message: _loadError ?? 'Gagal memuat template.', onRetry: _load)
          : Column(
              children: [
                if (_loading) const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      try {
                        await _refreshDetail();
                      } on AppFailure catch (failure) {
                        if (mounted) {
                          _showError(failure.message);
                        }
                      }
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      children: [
                        Text(
                          detail.name.isEmpty ? detail.code : detail.name,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        if (detail.description != null &&
                            detail.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            detail.description!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (detail.versions.isNotEmpty)
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final version in detail.versions)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      key: Key(
                                        'checklist-version-${version.id}',
                                      ),
                                      label: Text(
                                        'v${version.versionNo} · ${version.statusLabel}',
                                      ),
                                      selected: version.id == selected?.id,
                                      showCheckmark: false,
                                      onSelected: _loading || _busy
                                          ? null
                                          : (_) => _switchVersion(version.id),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 12),
                        if (detail.hasDraft &&
                            selected != null &&
                            !selected.isDraft)
                          _InfoBanner(
                            text:
                                'Versi draft tersedia. Pilih chip Draft untuk mengubah isi template.',
                          ),
                        if (selected == null)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Text(
                              'Template belum memiliki versi.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AimsColors.muted),
                            ),
                          )
                        else ...[
                          if (selected.isDraft)
                            _InfoBanner(
                              text: canUpdate
                                  ? 'Versi draft bisa diubah. Publish agar bisa dipilih saat Mulai Audit.'
                                  : 'Versi draft hanya bisa dilihat. Anda tidak memiliki izin mengubah checklist.',
                            )
                          else
                            const _InfoBanner(
                              text:
                                  'Versi published bersifat beku. Buat versi draft untuk mengubah isi template.',
                            ),
                          const SizedBox(height: 12),
                          if (!detail.hasDraft && canUpdate)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: OutlinedButton.icon(
                                key: const Key('checklist-create-draft'),
                                onPressed: _busy ? null : _createDraft,
                                icon: const Icon(Icons.difference_outlined),
                                label: const Text('Buat versi draft'),
                              ),
                            ),
                          if (selected.sections.isEmpty && !editable)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                'Belum ada bagian atau pertanyaan.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AimsColors.muted),
                              ),
                            ),
                          for (var index = 0;
                              index < selected.sections.length;
                              index++)
                            _SectionCard(
                              section: selected.sections[index],
                              editable: editable,
                              busy: _busy,
                              isoLabels: isoLabels,
                              onAddItem: () =>
                                  _addItem(selected.sections[index]),
                              onDeleteSection: () =>
                                  _deleteSection(selected.sections[index]),
                              onDeleteItem: _deleteItem,
                              onEditItem: _editItem,
                              onAddIso: _addIsoLink,
                              onRemoveIso: _removeIsoLink,
                            ),
                          if (editable) ...[
                            const SizedBox(height: 4),
                            OutlinedButton.icon(
                              key: const Key('checklist-add-section'),
                              onPressed: _addSection,
                              icon: const Icon(Icons.add),
                              label: const Text('Tambah bagian'),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
                if (canPublish && selected != null && selected.isDraft)
                  StickyActionBar(
                    child: FilledButton.icon(
                      key: const Key('checklist-publish'),
                      onPressed: _busy ? null : _publish,
                      icon: const Icon(Icons.publish_outlined),
                      label: const Text('Publikasikan'),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 36,
              color: AimsColors.muted,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AimsColors.navy.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.section,
    required this.editable,
    required this.busy,
    required this.isoLabels,
    required this.onAddItem,
    required this.onDeleteSection,
    required this.onDeleteItem,
    required this.onEditItem,
    required this.onAddIso,
    required this.onRemoveIso,
  });

  final ChecklistSection section;
  final bool editable;
  final bool busy;
  final Map<String, String> isoLabels;
  final VoidCallback onAddItem;
  final VoidCallback onDeleteSection;
  final ValueChanged<ChecklistItem> onDeleteItem;
  final ValueChanged<ChecklistItem> onEditItem;
  final ValueChanged<ChecklistItem> onAddIso;
  final ValueChanged<ChecklistIsoLink> onRemoveIso;

  @override
  Widget build(BuildContext context) {
    final heading = '${section.sectionNo?.trim().isNotEmpty ?? false ? '${section.sectionNo}. ' : ''}${section.title}';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    heading,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (editable)
                  IconButton(
                    key: Key('checklist-delete-section-${section.id}'),
                    tooltip: 'Hapus bagian',
                    visualDensity: VisualDensity.compact,
                    onPressed: busy ? null : onDeleteSection,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AimsColors.nonComply,
                    ),
                  ),
              ],
            ),
            if (section.items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Belum ada pertanyaan.',
                  style: TextStyle(fontSize: 13, color: AimsColors.muted),
                ),
              ),
            for (final item in section.items)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.itemNo?.trim().isNotEmpty ?? false ? '${item.itemNo}  ' : ''}${item.questionText}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          if (item.guidance != null &&
                              item.guidance!.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                item.guidance!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AimsColors.muted,
                                ),
                              ),
                            ),
                          if (item.isoLinks.isNotEmpty || editable) ...[
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                for (final link in item.isoLinks)
                                  InputChip(
                                    key: Key(
                                      'checklist-iso-link-${link.id}',
                                    ),
                                    label: Text(
                                      isoLabels[link.isoRequirementId] ??
                                          'ISO',
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    deleteIcon: editable
                                        ? const Icon(Icons.close, size: 14)
                                        : null,
                                    onDeleted: editable
                                        ? () => onRemoveIso(link)
                                        : null,
                                  ),
                                if (editable)
                                  ActionChip(
                                    key: Key('checklist-add-iso-${item.id}'),
                                    avatar: const Icon(Icons.add, size: 16),
                                    label: const Text('Kaitkan ISO'),
                                    visualDensity: VisualDensity.compact,
                                    onPressed: busy
                                        ? null
                                        : () => onAddIso(item),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (editable) ...[
                      IconButton(
                        key: Key('checklist-edit-item-${item.id}'),
                        tooltip: 'Ubah pertanyaan',
                        visualDensity: VisualDensity.compact,
                        onPressed: busy ? null : () => onEditItem(item),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                      ),
                      IconButton(
                        key: Key('checklist-delete-item-${item.id}'),
                        tooltip: 'Hapus pertanyaan',
                        visualDensity: VisualDensity.compact,
                        onPressed: busy ? null : () => onDeleteItem(item),
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: AimsColors.nonComply,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (editable)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: Key('checklist-add-item-${section.id}'),
                  onPressed: busy ? null : onAddItem,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah pertanyaan'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChecklistFormSheet extends StatefulWidget {
  const _ChecklistFormSheet({
    required this.title,
    required this.primaryLabel,
    required this.requiredMessage,
    this.secondaryLabel,
    this.primaryInitial,
    this.secondaryInitial,
    this.expectedEvidenceInitial,
    this.masterActivityIdInitial,
    this.isRequiredInitial = true,
    this.showMetadata = false,
    this.bankOptions = const [],
    this.activityOptions = const [],
  });

  final String title;
  final String primaryLabel;
  final String? secondaryLabel;
  final String requiredMessage;
  final String? primaryInitial;
  final String? secondaryInitial;
  final String? expectedEvidenceInitial;
  final String? masterActivityIdInitial;
  final bool isRequiredInitial;
  final bool showMetadata;
  final List<LookupOption> bankOptions;
  final List<LookupOption> activityOptions;

  @override
  State<_ChecklistFormSheet> createState() => _ChecklistFormSheetState();
}

class _ChecklistFormSheetState extends State<_ChecklistFormSheet> {
  late final TextEditingController _primary;
  late final TextEditingController _secondary;
  late final TextEditingController _expected;
  String? _bankId;
  String? _masterActivityId;
  late bool _isRequired;
  String? _error;

  @override
  void initState() {
    super.initState();
    _primary = TextEditingController(text: widget.primaryInitial ?? '');
    _secondary = TextEditingController(text: widget.secondaryInitial ?? '');
    _expected = TextEditingController(
      text: widget.expectedEvidenceInitial ?? '',
    );
    _masterActivityId = widget.masterActivityIdInitial;
    _isRequired = widget.isRequiredInitial;
  }

  @override
  void dispose() {
    _primary.dispose();
    _secondary.dispose();
    _expected.dispose();
    super.dispose();
  }

  void _submit() {
    final primary = _primary.text.trim();
    if (primary.isEmpty) {
      setState(() => _error = widget.requiredMessage);
      return;
    }
    Navigator.of(context).pop((
      primary: primary,
      secondary: _secondary.text.trim(),
      bankId: _bankId,
      expectedEvidence: _expected.text.trim(),
      masterActivityId: _masterActivityId,
      isRequired: _isRequired,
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
                widget.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('checklist-form-primary'),
                controller: _primary,
                autofocus: true,
                maxLines: 3,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: widget.primaryLabel),
              ),
              if (widget.secondaryLabel != null) ...[
                const SizedBox(height: 12),
                TextField(
                  key: const Key('checklist-form-secondary'),
                  controller: _secondary,
                  maxLines: 2,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: widget.secondaryLabel,
                  ),
                ),
              ],
              if (widget.bankOptions.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: const Key('checklist-form-bank'),
                  initialValue: _bankId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Bank pertanyaan (opsional)',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tanpa bank pertanyaan'),
                    ),
                    for (final option in widget.bankOptions)
                      DropdownMenuItem<String?>(
                        value: option.id,
                        child: Text(
                          option.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _bankId = value),
                ),
              ],
              if (widget.showMetadata) ...[
                const SizedBox(height: 12),
                TextField(
                  key: const Key('checklist-form-expected'),
                  controller: _expected,
                  maxLines: 2,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Bukti yang diharapkan (opsional)',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: const Key('checklist-form-activity'),
                  initialValue: _masterActivityId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Aktivitas terkait (opsional)',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Semua aktivitas'),
                    ),
                    for (final option in widget.activityOptions)
                      DropdownMenuItem<String?>(
                        value: option.id,
                        child: Text(
                          option.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _masterActivityId = value),
                ),
                SwitchListTile(
                  key: const Key('checklist-form-required'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Wajib dijawab'),
                  value: _isRequired,
                  onChanged: (value) => setState(() => _isRequired = value),
                ),
              ],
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
                key: const Key('checklist-form-submit'),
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
