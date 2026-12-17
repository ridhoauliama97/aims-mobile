import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/lookup_sheet.dart';
import '../../core/widgets/mobile_page_header.dart';
import '../../core/widgets/scrollable_page.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/sticky_action_bar.dart';
import '../../data/models/finding_detail.dart';
import '../../data/models/lookup_option.dart';
import '../../data/models/workflow_action.dart';
import '../auth/permissions.dart';
import '../collaboration/comments_section.dart';
import '../session/session_controller.dart';
import 'finding_list_view.dart';
import 'widgets/finding_evidence_strip.dart';

final findingDetailProvider = FutureProvider.autoDispose
    .family<FindingDetail, String>(
      (ref, id) => ref.watch(findingRepositoryProvider).detail(id),
    );

class FindingDetailScreen extends ConsumerStatefulWidget {
  const FindingDetailScreen({super.key, required this.findingId});

  final String findingId;

  @override
  ConsumerState<FindingDetailScreen> createState() =>
      _FindingDetailScreenState();
}

class _FindingDetailScreenState extends ConsumerState<FindingDetailScreen> {
  bool _acting = false;
  String? _error;

  Future<void> _editFinding() async {
    final updated = await context.push<bool>(
      '/capa/findings/${widget.findingId}/edit',
    );
    if (updated == true && mounted) {
      ref.invalidate(findingDetailProvider(widget.findingId));
      ref.invalidate(findingListProvider);
      await ref.read(findingDetailProvider(widget.findingId).future);
    }
  }

  Future<void> _createCapa() async {
    final created = await context.push<bool>(
      '/capa/findings/${widget.findingId}/capa/new',
    );
    if (created == true && mounted) {
      ref.invalidate(findingDetailProvider(widget.findingId));
      ref.invalidate(findingListProvider);
      await ref.read(findingDetailProvider(widget.findingId).future);
    }
  }

  Future<void> _runAction(WorkflowAction action) async {
    if (_acting) {
      return;
    }
    String? comment;
    String? userId;
    String? employeeId;
    String? unitId;
    if (action.actionCode == 'assign') {
      final assignee = await _pickAssignee();
      if (assignee == null || !mounted) {
        return;
      }
      userId = assignee.userId;
      employeeId = assignee.employeeId;
      unitId = assignee.unitId;
    }
    if (action.requiresComment) {
      comment = await showDialog<String>(
        context: context,
        builder: (_) =>
            _FindingCommentDialog(title: findingActionLabel(action.actionCode)),
      );
      if (comment == null || !mounted) {
        return;
      }
    } else if (action.actionCode != 'assign') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Lanjutkan aksi?'),
          content: Text(
            'Status temuan akan diubah lewat aksi "${findingActionLabel(action.actionCode)}".',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Lanjutkan'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) {
        return;
      }
    }
    setState(() {
      _acting = true;
      _error = null;
    });
    try {
      await ref
          .read(findingRepositoryProvider)
          .transition(
            widget.findingId,
            action.actionCode,
            comment: comment,
            assigneeUserId: userId,
            assigneeEmployeeId: employeeId,
            assigneeOrganizationUnitId: unitId,
          );
      ref.invalidate(findingDetailProvider(widget.findingId));
      ref.invalidate(findingListProvider);
      if (mounted) {
        await ref.read(findingDetailProvider(widget.findingId).future);
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _error = failure.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Aksi gagal. Coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() => _acting = false);
      }
    }
  }

  Future<({String? userId, String? employeeId, String? unitId})?>
  _pickAssignee() async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AimsColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Tugaskan temuan ke')),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Pengguna'),
              onTap: () => Navigator.of(context).pop('user'),
            ),
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Employee'),
              onTap: () => Navigator.of(context).pop('employee'),
            ),
            ListTile(
              leading: const Icon(Icons.apartment_outlined),
              title: const Text('Unit organisasi'),
              onTap: () => Navigator.of(context).pop('unit'),
            ),
          ],
        ),
      ),
    );
    if (kind == null || !mounted) {
      return null;
    }
    final (path, title) = switch (kind) {
      'employee' => ('/employees', 'Pilih employee'),
      'unit' => ('/organization-units', 'Pilih unit organisasi'),
      _ => ('/users', 'Pilih pengguna'),
    };
    final option = await showLookupSheet(context, path: path, title: title);
    if (option == null) {
      return null;
    }
    return (
      userId: kind == 'user' ? option.id : null,
      employeeId: kind == 'employee' ? option.id : null,
      unitId: kind == 'unit' ? option.id : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(findingDetailProvider(widget.findingId));
    final profile = ref.watch(currentUserProfileProvider);
    final online = ref.watch(connectivityOnlineProvider).value ?? true;
    final types =
        ref.watch(findingTypesProvider).value ?? const <LookupOption>[];
    final classifications =
        ref.watch(findingClassificationsProvider).value ??
        const <LookupOption>[];
    final users = ref.watch(usersProvider).value ?? const <String, String>{};
    final employees =
        ref.watch(employeesProvider).value ?? const <String, String>{};
    final units =
        ref.watch(organizationUnitsProvider).value ?? const <String, String>{};
    final canEdit =
        profile != null &&
        can(profile, 'findings:update') &&
        (value.value?.isEditable ?? false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Temuan'),
        actions: [
          if (canEdit)
            IconButton(
              tooltip: 'Ubah temuan',
              onPressed: _editFinding,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: AsyncView<FindingDetail>(
        value: value,
        onRetry: () => ref.invalidate(findingDetailProvider(widget.findingId)),
        builder: (detail) {
          final canCreate =
              profile != null &&
              can(profile, 'corrective_actions:create') &&
              detail.canAddCapa;
          final typeLabel = lookupLabelFor(types, detail.summary.findingTypeId);
          final classificationLabel = lookupLabelFor(
            classifications,
            detail.summary.findingClassificationId,
          );
          final assignment = detail.assignment;
          final pic = assignment?.assigneeUserId != null
              ? users[assignment!.assigneeUserId] ?? assignment.assigneeUserId
              : assignment?.assigneeEmployeeId != null
              ? employees[assignment!.assigneeEmployeeId] ??
                    assignment.assigneeEmployeeId
              : assignment?.assigneeOrganizationUnitId != null
              ? units[assignment!.assigneeOrganizationUnitId] ??
                    assignment.assigneeOrganizationUnitId
              : null;
          final sourceTypes = detail.sources
              .map((source) => findingSourceLabel(source.sourceType))
              .toSet()
              .join(', ');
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
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (typeLabel != null)
                              _Block(label: 'Jenis temuan', value: typeLabel),
                            if (classificationLabel != null)
                              _Block(
                                label: 'Klasifikasi',
                                value: classificationLabel,
                              ),
                            if (pic != null) _Block(label: 'PIC', value: pic),
                            if (sourceTypes.isNotEmpty)
                              _Block(
                                label: 'Sumber transaksi',
                                value: sourceTypes,
                              ),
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
                            if (detail.correctiveActions.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Tindakan CAPA',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              for (final capa in detail.correctiveActions)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: InkWell(
                                    key: ValueKey('finding-capa-${capa.id}'),
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () =>
                                        context.push('/capa/${capa.id}'),
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AimsColors.surface,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AimsColors.border,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  capa.actionNo,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelSmall,
                                                ),
                                              ),
                                              StatusBadge(status: capa.status),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            capa.title,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium,
                                          ),
                                          if (capa.dueDate != null)
                                            Text(
                                              'Jatuh tempo ${formatDate(capa.dueDate!)}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                _error!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AimsColors.nonComply,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AimsColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AimsColors.border),
                              ),
                              child: FindingEvidenceStrip(
                                findingId: detail.id,
                                enabled: canEdit,
                              ),
                            ),
                            const SizedBox(height: 12),
                            CommentsSection(
                              entityType: 'finding',
                              entityId: widget.findingId,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (canCreate || detail.actions.isNotEmpty)
                StickyActionBar(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (detail.actions.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final action in detail.actions)
                              OutlinedButton(
                                onPressed: _acting || !online
                                    ? null
                                    : () => _runAction(action),
                                child: Text(
                                  findingActionLabel(action.actionCode),
                                ),
                              ),
                          ],
                        ),
                      if (detail.actions.isNotEmpty && canCreate)
                        const SizedBox(height: 8),
                      if (canCreate)
                        FilledButton.icon(
                          onPressed: _createCapa,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Buat CAPA'),
                        ),
                      if (detail.actions.isNotEmpty && !online)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'Butuh koneksi untuk melanjutkan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AimsColors.pending,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

String findingSourceLabel(String type) => switch (type) {
  'audit_plan' => 'Rencana audit',
  'audit_response' => 'Checklist audit',
  'five_s_assessment_item' => 'Penilaian 5S',
  'p3_assessment_item' => 'Penilaian P3',
  'manual' => 'Manual',
  _ => type,
};

String findingActionLabel(String code) => switch (code) {
  'assign' => 'Tugaskan',
  'plan_action' => 'Rencanakan tindakan',
  'start' => 'Mulai tindakan',
  'submit' => 'Ajukan verifikasi',
  'verify' => 'Verifikasi',
  'reject' => 'Tolak',
  'resume' => 'Lanjutkan',
  'close' => 'Tutup temuan',
  'reopen' => 'Buka kembali',
  'cancel' => 'Batalkan temuan',
  _ => code,
};

class _FindingCommentDialog extends StatefulWidget {
  const _FindingCommentDialog({required this.title});

  final String title;

  @override
  State<_FindingCommentDialog> createState() => _FindingCommentDialogState();
}

class _FindingCommentDialogState extends State<_FindingCommentDialog> {
  final _comment = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _comment.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Komentar wajib diisi.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('finding-comment'),
        controller: _comment,
        maxLines: 3,
        autofocus: true,
        decoration: InputDecoration(labelText: 'Komentar', errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Kirim')),
      ],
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
