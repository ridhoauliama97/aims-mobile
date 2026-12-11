import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/five_s_item.dart';

enum FiveSStage { observation, scoring, readOnly }

class CriterionCard extends StatefulWidget {
  const CriterionCard({
    super.key,
    required this.item,
    required this.stage,
    required this.pending,
    required this.failed,
    required this.onChanged,
    required this.onRetry,
    required this.onDiscard,
    required this.evidence,
  });

  final FiveSItem item;
  final FiveSStage stage;
  final bool pending;
  final bool failed;
  final ValueChanged<FiveSItemUpdate> onChanged;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;
  final Widget evidence;

  @override
  State<CriterionCard> createState() => _CriterionCardState();
}

class _CriterionCardState extends State<CriterionCard> {
  late final TextEditingController _remarks;
  late final TextEditingController _evidenceSummary;
  final _remarksFocus = FocusNode();
  final _evidenceFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _remarks = TextEditingController(text: widget.item.remarks ?? '');
    _evidenceSummary = TextEditingController(
      text: widget.item.objectiveEvidenceSummary ?? '',
    );
    _remarksFocus.addListener(() {
      if (!_remarksFocus.hasFocus) {
        _saveRemarks();
      }
    });
    _evidenceFocus.addListener(() {
      if (!_evidenceFocus.hasFocus) {
        _saveEvidenceSummary();
      }
    });
  }

  @override
  void didUpdateWidget(covariant CriterionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_remarksFocus.hasFocus &&
        oldWidget.item.remarks != widget.item.remarks) {
      _remarks.text = widget.item.remarks ?? '';
    }
    if (!_evidenceFocus.hasFocus &&
        oldWidget.item.objectiveEvidenceSummary !=
            widget.item.objectiveEvidenceSummary) {
      _evidenceSummary.text = widget.item.objectiveEvidenceSummary ?? '';
    }
  }

  @override
  void dispose() {
    _remarks.dispose();
    _evidenceSummary.dispose();
    _remarksFocus.dispose();
    _evidenceFocus.dispose();
    super.dispose();
  }

  void _saveRemarks() {
    final text = _remarks.text.trim();
    if (text == (widget.item.remarks ?? '')) {
      return;
    }
    widget.onChanged(FiveSItemUpdate.remarks(text.isEmpty ? null : text));
  }

  void _saveEvidenceSummary() {
    final text = _evidenceSummary.text.trim();
    if (text == (widget.item.objectiveEvidenceSummary ?? '')) {
      return;
    }
    widget.onChanged(FiveSItemUpdate.evidenceSummary(text.isEmpty ? null : text));
  }

  Future<void> _confirmDiscard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Perubahan yang belum tersinkron akan hilang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.onDiscard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final item = widget.item;
    final readOnly = widget.stage == FiveSStage.readOnly;
    final maxScore = item.criterion.maxScore;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (item.criterion.criterionNo != null)
                Text(
                  item.criterion.criterionNo!,
                  style: textTheme.labelSmall,
                ),
              const SizedBox(width: 8),
              _Tag(
                label: item.criterion.isRequired ? 'Wajib' : 'Opsional',
                color: item.criterion.isRequired
                    ? AimsColors.navy
                    : AimsColors.muted,
              ),
              if (item.isGap) ...[
                const SizedBox(width: 6),
                const _Tag(label: 'Gap', color: AimsColors.pending),
              ],
              const Spacer(),
              if (maxScore != null)
                Text(
                  'maks ${_number(maxScore)}',
                  style: textTheme.labelSmall,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.criterion.description, style: textTheme.bodyMedium),
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AimsColors.paper,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AimsColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kriteria penerimaan', style: textTheme.labelSmall),
                const SizedBox(height: 2),
                Text(
                  item.criterion.acceptanceCriteria ?? 'Belum ditentukan',
                  style: textTheme.bodySmall,
                ),
                if (item.criterion.evidenceRequired) ...[
                  const SizedBox(height: 8),
                  Text('Bukti wajib', style: textTheme.labelSmall),
                  const SizedBox(height: 2),
                  Text(
                    item.criterion.evidenceGuidance ??
                        'Lampirkan bukti objektif.',
                    style: textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _remarks,
            focusNode: _remarksFocus,
            enabled: !readOnly,
            maxLines: 2,
            textInputAction: TextInputAction.newline,
            decoration: const InputDecoration(
              labelText: 'Catatan pengamatan',
            ),
            onFieldSubmitted: (_) => _saveRemarks(),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _evidenceSummary,
            focusNode: _evidenceFocus,
            enabled: !readOnly,
            maxLines: 2,
            textInputAction: TextInputAction.newline,
            decoration: const InputDecoration(
              labelText: 'Ringkasan bukti objektif',
            ),
            onFieldSubmitted: (_) => _saveEvidenceSummary(),
          ),
          const SizedBox(height: 12),
          widget.evidence,
          if (item.finding != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AimsColors.pending.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AimsColors.pending.withValues(alpha: 0.30),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.flag_outlined,
                    size: 16,
                    color: AimsColors.pending,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Temuan ${item.finding!.findingNo ?? '-'} · ${statusLabel(item.finding!.status)}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (widget.failed) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 16,
                  color: AimsColors.nonComply,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Gagal disinkronkan.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AimsColors.nonComply,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onRetry,
                  child: const Text('Coba lagi'),
                ),
                TextButton(
                  onPressed: _confirmDiscard,
                  child: const Text('Buang'),
                ),
              ],
            ),
          ] else if (widget.pending) ...[
            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 16,
                  color: AimsColors.pending,
                ),
                SizedBox(width: 6),
                Text(
                  'Menunggu sinkron.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AimsColors.pending,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Barlow',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

String _number(double value) {
  return value == value.truncateToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
}
