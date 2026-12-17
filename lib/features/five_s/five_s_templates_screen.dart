import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/sticky_action_bar.dart';
import '../../data/models/five_s_template.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class FiveSTemplatesScreen extends ConsumerWidget {
  const FiveSTemplatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    if (profile != null && !can(profile, 'five_s_templates:read')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Template 5S')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses template 5S.'),
        ),
      );
    }
    final value = ref.watch(fiveSTemplateListProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Template 5S'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(fiveSTemplateListProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<List<FiveSTemplate>>(
        value: value,
        onRetry: () => ref.invalidate(fiveSTemplateListProvider),
        builder: (templates) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(fiveSTemplateListProvider);
              try {
                await ref.read(fiveSTemplateListProvider.future);
              } catch (_) {
                // Rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                if (templates.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Text(
                      'Belum ada template 5S.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AimsColors.muted),
                    ),
                  )
                else
                  for (final template in templates)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        key: Key('five-s-template-${template.id}'),
                        leading: const Icon(
                          Icons.grid_view_outlined,
                          color: AimsColors.navy,
                        ),
                        title: Text(
                          template.name.isEmpty ? template.code : template.name,
                        ),
                        subtitle: Text(
                          '${template.code} · ${template.currentVersionId == null ? 'Belum published' : 'Published tersedia'}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await context.push(
                            '/five-s/templates/${template.id}',
                          );
                          ref.invalidate(fiveSTemplateListProvider);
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

class FiveSTemplateDetailScreen extends ConsumerStatefulWidget {
  const FiveSTemplateDetailScreen({super.key, required this.templateId});

  final String templateId;

  @override
  ConsumerState<FiveSTemplateDetailScreen> createState() =>
      _FiveSTemplateDetailScreenState();
}

class _FiveSTemplateDetailScreenState
    extends ConsumerState<FiveSTemplateDetailScreen> {
  FiveSTemplateDetail? _detail;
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
        .read(fiveSTemplateRepositoryProvider)
        .detail(widget.templateId, versionId: target);
    if (!mounted) {
      return;
    }
    setState(() {
      _detail = detail;
      _versionId = detail.selectedVersion?.id ?? target;
    });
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
    bool invalidateList = false,
  }) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    var changed = false;
    try {
      await action();
      changed = true;
      if (invalidateList) {
        ref.invalidate(fiveSTemplateListProvider);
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

  Future<bool> _confirm(String title, String message, String label) async {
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
            child: Text(label),
          ),
        ],
      ),
    );
    return result ?? false;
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

  Future<void> _createDraft() async {
    final detail = _detail;
    if (detail == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    var changed = false;
    try {
      final draftId = await ref
          .read(fiveSTemplateRepositoryProvider)
          .createDraftVersion(detail.id);
      changed = true;
      ref.invalidate(fiveSTemplateListProvider);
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

  Future<void> _openCriterionForm({
    FiveSCriterion? existing,
  }) async {
    final detail = _detail;
    final version = detail?.selectedVersion;
    if (detail == null || version == null || !version.isDraft) {
      return;
    }
    final result = await showModalBottomSheet<_CriterionResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) => _CriterionFormSheet(
        existing: existing,
        domains: detail.domains,
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    final next = version.criteria.fold<int>(
      0,
      (max, item) =>
          (item.sequenceNo ?? 0) > max ? item.sequenceNo! : max,
    ) + 1;
    await _mutate(
      () {
        final repo = ref.read(fiveSTemplateRepositoryProvider);
        if (existing == null) {
          return repo.createCriterion(
            versionId: version.id,
            domainId: result.domainId,
            description: result.description,
            criterionNo: result.criterionNo,
            maxScore: result.maxScore,
            weight: result.weight,
            sequenceNo: next,
            isRequired: result.isRequired,
            evidenceRequired: result.evidenceRequired,
            acceptanceCriteria: result.acceptanceCriteria,
            evidenceGuidance: result.evidenceGuidance,
          );
        }
        return repo.updateCriterion(
          existing.id,
          domainId: result.domainId,
          criterionNo: result.criterionNo ?? '',
          description: result.description,
          maxScore: result.maxScore,
          weight: result.weight,
          isRequired: result.isRequired,
          evidenceRequired: result.evidenceRequired,
          acceptanceCriteria: result.acceptanceCriteria,
          evidenceGuidance: result.evidenceGuidance,
        );
      },
      successMessage: existing == null
          ? 'Kriteria ditambahkan.'
          : 'Kriteria diperbarui.',
    );
  }

  Future<void> _deleteCriterion(FiveSCriterion criterion) async {
    final confirmed = await _confirm(
      'Hapus kriteria?',
      criterion.description,
      'Hapus',
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _mutate(
      () => ref
          .read(fiveSTemplateRepositoryProvider)
          .deleteCriterion(criterion.id),
      successMessage: 'Kriteria dihapus.',
    );
  }

  Future<void> _publish() async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    final confirmed = await _confirm(
      'Publikasikan versi draft?',
      'Versi ini menjadi template 5S aktif untuk jadwal baru. Versi published sebelumnya diarsipkan.',
      'Publikasikan',
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _mutate(
      () => ref
          .read(fiveSTemplateRepositoryProvider)
          .publishVersion(version.id),
      successMessage: 'Versi dipublikasikan.',
      invalidateList: true,
    );
  }

  Future<void> _editScoringConfig() async {
    final version = _detail?.selectedVersion;
    if (version == null || !version.isDraft) {
      return;
    }
    final result = await showModalBottomSheet<Map<String, dynamic>?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) =>
          _ScoringConfigSheet(initial: version.scoringConfig),
    );
    if (result == null || !mounted) {
      return;
    }
    await _mutate(
      () => ref
          .read(fiveSTemplateRepositoryProvider)
          .updateScoringConfig(version.id, result),
      successMessage: 'Konfigurasi skor disimpan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    final canUpdate = profile != null && can(profile, 'five_s_templates:update');
    final canPublish =
        profile != null && can(profile, 'five_s_templates:publish');
    final detail = _detail;
    final selected = detail?.selectedVersion;
    final editable =
        selected != null && selected.isDraft && canUpdate && !_busy;
    final domainLabels = {
      for (final domain in detail?.domains ?? const <FiveSDomainRef>[])
        domain.id: '${domain.code} — ${domain.name}',
    };

    return Scaffold(
      appBar: AppBar(title: Text(detail?.code ?? 'Template 5S')),
      body: detail == null && _loading
          ? const Center(child: CircularProgressIndicator())
          : detail == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_loadError ?? 'Gagal memuat template.'),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _load,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            )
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
                          detail.name,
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
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final version in detail.versions)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    key: Key(
                                      'five-s-version-${version.id}',
                                    ),
                                    label: Text(
                                      'v${version.versionNo} · ${version.status}',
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
                        const SizedBox(height: 10),
                        if (selected == null)
                          const Text(
                            'Template belum memiliki versi.',
                            style: TextStyle(color: AimsColors.muted),
                          )
                        else ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AimsColors.navy.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              selected.isDraft
                                  ? (canUpdate
                                        ? 'Versi draft bisa diubah. Publish agar bisa dipakai di jadwal 5S baru.'
                                        : 'Versi draft hanya bisa dilihat.')
                                  : 'Versi published bersifat beku. Buat versi draft untuk mengubah kriteria/bobot.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (!detail.hasDraft && canUpdate)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: OutlinedButton.icon(
                                key: const Key('five-s-create-draft'),
                                onPressed: _busy ? null : _createDraft,
                                icon: const Icon(Icons.difference_outlined),
                                label: const Text('Buat versi draft'),
                              ),
                            ),
                          _scoringSummary(selected.scoringConfig),
                          if (editable)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: OutlinedButton.icon(
                                key: const Key('five-s-edit-scoring'),
                                onPressed: _editScoringConfig,
                                icon: const Icon(Icons.tune_outlined),
                                label: const Text('Ubah konfigurasi skor'),
                              ),
                            ),
                          const SizedBox(height: 8),
                          if (selected.criteria.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Text(
                                'Belum ada kriteria.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AimsColors.muted),
                              ),
                            ),
                          for (final criterion in selected.criteria)
                            _CriterionCard(
                              criterion: criterion,
                              domainLabel:
                                  domainLabels[criterion.domainId] ??
                                  criterion.domainId,
                              editable: editable,
                              busy: _busy,
                              onEdit: () =>
                                  _openCriterionForm(existing: criterion),
                              onDelete: () => _deleteCriterion(criterion),
                            ),
                          if (editable)
                            OutlinedButton.icon(
                              key: const Key('five-s-add-criterion'),
                              onPressed: () => _openCriterionForm(),
                              icon: const Icon(Icons.add),
                              label: const Text('Tambah kriteria'),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (canPublish && selected != null && selected.isDraft)
                  StickyActionBar(
                    child: FilledButton.icon(
                      key: const Key('five-s-publish'),
                      onPressed: _busy ? null : _publish,
                      icon: const Icon(Icons.publish_outlined),
                      label: const Text('Publikasikan'),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _scoringSummary(Map<String, dynamic>? config) {
    if (config == null) {
      return const Text(
        'Konfigurasi skor: default backend (belum diatur khusus).',
        style: TextStyle(fontSize: 12, color: AimsColors.muted),
      );
    }
    final domain = config['domain'] is Map
        ? Map<String, dynamic>.from(config['domain'] as Map)
        : const <String, dynamic>{};
    final total = config['total'] is Map
        ? Map<String, dynamic>.from(config['total'] as Map)
        : const <String, dynamic>{};
    final gapRule = config['gap_rule'] is Map
        ? Map<String, dynamic>.from(config['gap_rule'] as Map)
        : null;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: AimsColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Konfigurasi skor',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Domain: ${domain['method'] ?? '—'}${domain['weighted'] == true ? ' (berbobot)' : ''}',
            style: const TextStyle(fontSize: 12),
          ),
          Text(
            'Total: ${total['method'] ?? '—'}',
            style: const TextStyle(fontSize: 12),
          ),
          if (gapRule != null && gapRule['below_percent_of_max'] != null)
            Text(
              'Batas gap: di bawah ${gapRule['below_percent_of_max']}%',
              style: const TextStyle(fontSize: 12),
            ),
        ],
      ),
    );
  }
}

class _CriterionCard extends StatelessWidget {
  const _CriterionCard({
    required this.criterion,
    required this.domainLabel,
    required this.editable,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
  });

  final FiveSCriterion criterion;
  final String domainLabel;
  final bool editable;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final heading = [
      if (criterion.criterionNo?.trim().isNotEmpty ?? false)
        criterion.criterionNo!.trim(),
      criterion.description,
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    heading,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                if (editable) ...[
                  IconButton(
                    key: Key('five-s-edit-criterion-${criterion.id}'),
                    tooltip: 'Ubah kriteria',
                    visualDensity: VisualDensity.compact,
                    onPressed: busy ? null : onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                  IconButton(
                    key: Key('five-s-delete-criterion-${criterion.id}'),
                    tooltip: 'Hapus kriteria',
                    visualDensity: VisualDensity.compact,
                    onPressed: busy ? null : onDelete,
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AimsColors.nonComply,
                    ),
                  ),
                ],
              ],
            ),
            Text(
              domainLabel,
              style: const TextStyle(fontSize: 12, color: AimsColors.muted),
            ),
            const SizedBox(height: 4),
            Text(
              'Max ${criterion.maxScore ?? '—'} · Bobot ${criterion.weight ?? '—'} · ${criterion.isRequired ? 'Wajib' : 'Opsional'}${criterion.evidenceRequired ? ' · Bukti wajib' : ''}',
              style: const TextStyle(fontSize: 12),
            ),
            if (criterion.acceptanceCriteria != null &&
                criterion.acceptanceCriteria!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Kriteria penerimaan: ${criterion.acceptanceCriteria}',
                style: const TextStyle(fontSize: 12, color: AimsColors.muted),
              ),
            ],
            if (criterion.evidenceGuidance != null &&
                criterion.evidenceGuidance!.trim().isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                'Panduan bukti: ${criterion.evidenceGuidance}',
                style: const TextStyle(fontSize: 12, color: AimsColors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CriterionResult {
  const _CriterionResult({
    required this.domainId,
    required this.criterionNo,
    required this.description,
    required this.maxScore,
    required this.weight,
    required this.isRequired,
    required this.evidenceRequired,
    required this.acceptanceCriteria,
    required this.evidenceGuidance,
  });

  final String domainId;
  final String? criterionNo;
  final String description;
  final double? maxScore;
  final double? weight;
  final bool isRequired;
  final bool evidenceRequired;
  final String? acceptanceCriteria;
  final String? evidenceGuidance;
}

class _CriterionFormSheet extends StatefulWidget {
  const _CriterionFormSheet({required this.domains, this.existing});

  final List<FiveSDomainRef> domains;
  final FiveSCriterion? existing;

  @override
  State<_CriterionFormSheet> createState() => _CriterionFormSheetState();
}

class _CriterionFormSheetState extends State<_CriterionFormSheet> {
  late final TextEditingController _no;
  late final TextEditingController _description;
  late final TextEditingController _maxScore;
  late final TextEditingController _weight;
  late final TextEditingController _acceptance;
  late final TextEditingController _evidenceGuidance;
  String? _domainId;
  late bool _isRequired;
  late bool _evidenceRequired;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _no = TextEditingController(text: existing?.criterionNo ?? '');
    _description = TextEditingController(text: existing?.description ?? '');
    _maxScore = TextEditingController(
      text: existing?.maxScore == null ? '' : '${existing!.maxScore}',
    );
    _weight = TextEditingController(
      text: existing?.weight == null ? '' : '${existing!.weight}',
    );
    _acceptance = TextEditingController(
      text: existing?.acceptanceCriteria ?? '',
    );
    _evidenceGuidance = TextEditingController(
      text: existing?.evidenceGuidance ?? '',
    );
    _domainId = existing?.domainId ??
        (widget.domains.isNotEmpty ? widget.domains.first.id : null);
    _isRequired = existing?.isRequired ?? true;
    _evidenceRequired = existing?.evidenceRequired ?? false;
  }

  @override
  void dispose() {
    _no.dispose();
    _description.dispose();
    _maxScore.dispose();
    _weight.dispose();
    _acceptance.dispose();
    _evidenceGuidance.dispose();
    super.dispose();
  }

  void _submit() {
    final description = _description.text.trim();
    final domainId = _domainId;
    if (domainId == null) {
      setState(() => _error = 'Domain wajib dipilih.');
      return;
    }
    if (description.isEmpty) {
      setState(() => _error = 'Deskripsi kriteria wajib diisi.');
      return;
    }
    final maxText = _maxScore.text.trim();
    final weightText = _weight.text.trim();
    final maxScore = maxText.isEmpty ? null : double.tryParse(maxText);
    final weight = weightText.isEmpty ? null : double.tryParse(weightText);
    if ((maxText.isNotEmpty && maxScore == null) ||
        (weightText.isNotEmpty && weight == null)) {
      setState(() => _error = 'Skor maksimum/bobot harus berupa angka.');
      return;
    }
    final no = _no.text.trim();
    final acceptance = _acceptance.text.trim();
    final guidance = _evidenceGuidance.text.trim();
    Navigator.of(context).pop(
      _CriterionResult(
        domainId: domainId,
        criterionNo: no.isEmpty ? null : no,
        description: description,
        maxScore: maxScore,
        weight: weight,
        isRequired: _isRequired,
        evidenceRequired: _evidenceRequired,
        acceptanceCriteria: acceptance.isEmpty ? null : acceptance,
        evidenceGuidance: guidance.isEmpty ? null : guidance,
      ),
    );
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
                widget.existing == null ? 'Tambah kriteria' : 'Ubah kriteria',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('five-s-criterion-domain'),
                initialValue: _domainId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Domain'),
                items: [
                  for (final domain in widget.domains)
                    DropdownMenuItem(
                      value: domain.id,
                      child: Text('${domain.code} — ${domain.name}'),
                    ),
                ],
                onChanged: (value) => setState(() => _domainId = value),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('five-s-criterion-no'),
                controller: _no,
                decoration: const InputDecoration(
                  labelText: 'No. kriteria (opsional)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('five-s-criterion-description'),
                controller: _description,
                maxLines: 3,
                minLines: 1,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi kriteria',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('five-s-criterion-max'),
                      controller: _maxScore,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Skor maksimum',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const Key('five-s-criterion-weight'),
                      controller: _weight,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Bobot'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('five-s-criterion-acceptance'),
                controller: _acceptance,
                maxLines: 2,
                minLines: 1,
                decoration: const InputDecoration(
                  labelText: 'Kriteria penerimaan',
                ),
              ),
              SwitchListTile(
                key: const Key('five-s-criterion-required'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Wajib dinilai'),
                value: _isRequired,
                onChanged: (value) => setState(() => _isRequired = value),
              ),
              SwitchListTile(
                key: const Key('five-s-criterion-evidence'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Bukti wajib'),
                value: _evidenceRequired,
                onChanged: (value) =>
                    setState(() => _evidenceRequired = value),
              ),
              if (_evidenceRequired) ...[
                const SizedBox(height: 6),
                TextField(
                  key: const Key('five-s-criterion-guidance'),
                  controller: _evidenceGuidance,
                  maxLines: 2,
                  minLines: 1,
                  decoration: const InputDecoration(
                    labelText: 'Panduan bukti',
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AimsColors.nonComply,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(
                key: const Key('five-s-criterion-submit'),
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

class _ScoringConfigSheet extends StatefulWidget {
  const _ScoringConfigSheet({required this.initial});

  final Map<String, dynamic>? initial;

  @override
  State<_ScoringConfigSheet> createState() => _ScoringConfigSheetState();
}

class _ScoringConfigSheetState extends State<_ScoringConfigSheet> {
  static const _domainMethods = ['sum', 'average', 'percent_of_max'];
  static const _totalMethods = ['sum', 'average', 'weighted_average'];

  late String _domainMethod;
  late String _totalMethod;
  late bool _weighted;
  late final TextEditingController _gapPercent;
  String? _error;

  @override
  void initState() {
    super.initState();
    final config = widget.initial ?? const <String, dynamic>{};
    final domain = config['domain'] is Map
        ? Map<String, dynamic>.from(config['domain'] as Map)
        : const <String, dynamic>{};
    final total = config['total'] is Map
        ? Map<String, dynamic>.from(config['total'] as Map)
        : const <String, dynamic>{};
    final gapRule = config['gap_rule'] is Map
        ? Map<String, dynamic>.from(config['gap_rule'] as Map)
        : null;
    _domainMethod = _domainMethods.contains(domain['method'])
        ? domain['method'] as String
        : 'average';
    _totalMethod = _totalMethods.contains(total['method'])
        ? total['method'] as String
        : 'average';
    _weighted = domain['weighted'] == true;
    _gapPercent = TextEditingController(
      text: gapRule?['below_percent_of_max']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _gapPercent.dispose();
    super.dispose();
  }

  void _submit() {
    final existing = widget.initial ?? const <String, dynamic>{};
    final existingTotal = existing['total'] is Map
        ? Map<String, dynamic>.from(existing['total'] as Map)
        : const <String, dynamic>{};
    final domainWeights = existingTotal['domain_weights'];
    if (_totalMethod == 'weighted_average' && domainWeights == null) {
      setState(
        () => _error =
            'Mode weighted_average membutuhkan bobot domain; pilih sum/average atau atur lewat web.',
      );
      return;
    }
    final gapText = _gapPercent.text.trim();
    final gapValue = gapText.isEmpty ? null : double.tryParse(gapText);
    if (gapText.isNotEmpty && (gapValue == null || gapValue < 0 || gapValue > 100)) {
      setState(() => _error = 'Batas gap harus angka 0–100.');
      return;
    }
    Navigator.of(context).pop(<String, dynamic>{
      'domain': {'method': _domainMethod, 'weighted': _weighted},
      'total': {
        'method': _totalMethod,
        'domain_weights': ?domainWeights,
      },
      if (gapValue != null) 'gap_rule': {'below_percent_of_max': gapValue},
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Konfigurasi skor 5S',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('five-s-scoring-domain-method'),
              initialValue: _domainMethod,
              decoration: const InputDecoration(labelText: 'Metode skor domain'),
              items: [
                for (final method in _domainMethods)
                  DropdownMenuItem(value: method, child: Text(method)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _domainMethod = value);
                }
              },
            ),
            SwitchListTile(
              key: const Key('five-s-scoring-weighted'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Domain berbobot'),
              value: _weighted,
              onChanged: (value) => setState(() => _weighted = value),
            ),
            DropdownButtonFormField<String>(
              key: const Key('five-s-scoring-total-method'),
              initialValue: _totalMethod,
              decoration: const InputDecoration(labelText: 'Metode total skor'),
              items: [
                for (final method in _totalMethods)
                  DropdownMenuItem(value: method, child: Text(method)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _totalMethod = value);
                }
              },
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('five-s-scoring-gap'),
              controller: _gapPercent,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Batas gap (% dari maksimum, opsional)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 13,
                  color: AimsColors.nonComply,
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              key: const Key('five-s-scoring-submit'),
              onPressed: _submit,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
