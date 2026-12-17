import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/audit_execution.dart';
import '../../data/outbox/sync_engine.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'checklist_controller.dart';
import 'finding_form_screen.dart';
import 'item_controller.dart';
import 'widgets/evidence_strip.dart';
import 'widgets/response_selector.dart';

class ItemScreen extends ConsumerStatefulWidget {
  const ItemScreen({
    super.key,
    required this.executionId,
    required this.itemId,
  });

  final String executionId;
  final String itemId;

  @override
  ConsumerState<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends ConsumerState<ItemScreen> {
  final _remarks = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  ({String executionId, String itemId}) get _key =>
      (executionId: widget.executionId, itemId: widget.itemId);

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focus
      ..removeListener(_onFocusChanged)
      ..dispose();
    _remarks.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focus.hasFocus) {
      _debounce?.cancel();
      ref.read(itemControllerProvider(_key).notifier).saveRemarks(_remarks.text);
    }
  }

  void _remarksChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 500),
      () => ref.read(itemControllerProvider(_key).notifier).saveRemarks(text),
    );
  }

  Future<void> _openFindingForm(AuditExecutionItem item) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => FindingFormScreen(
          executionId: widget.executionId,
          itemId: item.id,
        ),
      ),
    );
    if (saved == true && context.mounted) {
      ref.invalidate(itemControllerProvider(_key));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<ItemState>>(itemControllerProvider(_key), (previous, next) {
      final text = next.value?.draftRemarks ?? '';
      if (!_focus.hasFocus && _remarks.text != text) {
        _remarks.text = text;
      }
    });
    ref.listen<SyncState>(syncControllerProvider, (previous, next) {
      if (previous?.lastStatus != SyncStatus.done && next.lastStatus == SyncStatus.done) {
        ref.invalidate(itemControllerProvider(_key));
      }
    });
    final value = ref.watch(itemControllerProvider(_key));
    final sync = ref.watch(syncControllerProvider);
    final checklistStatus = ref
        .watch(checklistControllerProvider(widget.executionId))
        .value
        ?.execution
        .status;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          value.value?.item.itemNo == null
              ? 'Item Checklist'
              : 'Item ${value.value!.item.itemNo}',
        ),
      ),
      body: Column(
        children: [
          const SyncBanner(),
          Expanded(
            child: AsyncView<ItemState>(
              value: value,
              onRetry: () => ref.invalidate(itemControllerProvider(_key)),
              builder: (state) {
                final item = state.item;
                final editable =
                    state.editable &&
                    (checklistStatus == null || checklistStatus == 'in_progress');
                final pending = sync.pendingItemIds.contains(item.id);
                final pendingRespond = sync.pendingRespondItemIds.contains(item.id);
                final pendingFinding = sync.pendingFindingItemIds.contains(item.id);
                final failed = pending && sync.lastStatus == SyncStatus.failed;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    if (item.sectionTitle != null)
                      Text(
                        item.sectionTitle!,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    const SizedBox(height: 6),
                    Text(
                      item.questionText,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (item.guidance != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AimsColors.slate.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline, size: 16, color: AimsColors.muted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.guidance!,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ResponseSelector(
                      value: item.response?.response,
                      enabled: editable,
                      onSelected: (response) => ref
                          .read(itemControllerProvider(_key).notifier)
                          .selectResponse(response),
                    ),
                    if (!editable) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.lock_outline, size: 15, color: AimsColors.muted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Audit sudah selesai. Checklist hanya dapat dilihat.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (item.finding != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.lock_outline, size: 15, color: AimsColors.muted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Jawaban dikunci pada Tidak sesuai karena sudah ada temuan.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text('Catatan', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _remarks,
                      focusNode: _focus,
                      maxLines: 3,
                      enabled: editable,
                      onChanged: editable ? _remarksChanged : null,
                      decoration: const InputDecoration(
                        hintText: 'Tambahkan catatan untuk item ini.',
                      ),
                    ),
                    const SizedBox(height: 24),
                    EvidenceStrip(
                      executionId: widget.executionId,
                      itemId: item.id,
                      enabled: editable && item.response != null,
                      disabledMessage: editable
                          ? null
                          : 'Audit sudah selesai; bukti tidak dapat diubah.',
                    ),
                    const SizedBox(height: 20),
                    if (item.finding != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AimsColors.pending.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AimsColors.pending.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.flag_outlined, size: 18, color: AimsColors.pending),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Temuan ${item.finding!.findingNo ?? ''} · ${item.finding!.status}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AimsColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (item.response?.response == 'non_comply' && editable)
                      OutlinedButton.icon(
                        onPressed: pendingRespond || pendingFinding
                            ? null
                            : () => _openFindingForm(item),
                        icon: const Icon(Icons.flag_outlined, size: 18),
                        label: Text(
                          pendingRespond
                              ? 'Sinkronkan jawaban dulu'
                              : pendingFinding
                              ? 'Temuan menunggu sinkron'
                              : 'Buat Temuan',
                        ),
                      ),
                    if (state.error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        state.error!.message,
                        style: const TextStyle(color: AimsColors.nonComply),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _StatusLine(
                      pending: pending,
                      failed: failed,
                      hasResponse: item.response != null,
                      hasDraft: state.draftRemarks != null,
                      onRetry: () => ref
                          .read(syncControllerProvider.notifier)
                          .retryItem(widget.executionId, item.id),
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

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.pending,
    required this.failed,
    required this.hasResponse,
    required this.hasDraft,
    required this.onRetry,
  });

  final bool pending;
  final bool failed;
  final bool hasResponse;
  final bool hasDraft;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (pending && failed) {
      return Row(
        children: [
          const Icon(Icons.error_outline, size: 16, color: AimsColors.nonComply),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(
              'Gagal disinkronkan.',
              style: TextStyle(fontSize: 13, color: AimsColors.nonComply),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      );
    }
    if (pending) {
      return const Row(
        children: [
          Icon(Icons.cloud_upload_outlined, size: 16, color: AimsColors.pending),
          SizedBox(width: 6),
          Text(
            'Menunggu sinkron.',
            style: TextStyle(fontSize: 13, color: AimsColors.pending),
          ),
        ],
      );
    }
    if (!hasResponse) {
      return Row(
        children: [
          const Icon(Icons.edit_note_outlined, size: 16, color: AimsColors.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              hasDraft
                  ? 'Draft lokal. Pilih jawaban untuk menyimpan.'
                  : 'Belum dijawab.',
              style: const TextStyle(fontSize: 13, color: AimsColors.muted),
            ),
          ),
        ],
      );
    }
    return const Row(
      children: [
        Icon(Icons.check_circle_outline, size: 16, color: AimsColors.comply),
        SizedBox(width: 6),
        Text(
          'Tersimpan.',
          style: TextStyle(fontSize: 13, color: AimsColors.muted),
        ),
      ],
    );
  }
}
