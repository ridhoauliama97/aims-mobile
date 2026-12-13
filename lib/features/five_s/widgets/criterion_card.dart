import 'dart:async';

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
    this.onInvalidChanged,
  });

  final FiveSItem item;
  final FiveSStage stage;
  final bool pending;
  final bool failed;
  final ValueChanged<FiveSItemUpdate> onChanged;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;
  final Widget evidence;
  final ValueChanged<bool>? onInvalidChanged;

  @override
  State<CriterionCard> createState() => _CriterionCardState();
}

class _CriterionCardState extends State<CriterionCard> {
  late final TextEditingController _remarks;
  late final TextEditingController _evidenceSummary;
  late final TextEditingController _score;
  late final TextEditingController _applicability;
  final _remarksFocus = FocusNode();
  final _evidenceFocus = FocusNode();
  final _scoreFocus = FocusNode();
  final _applicabilityFocus = FocusNode();
  String? _conformity;
  String? _scoreError;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _remarks = TextEditingController(text: widget.item.remarks ?? '');
    _evidenceSummary = TextEditingController(
      text: widget.item.objectiveEvidenceSummary ?? '',
    );
    _score = TextEditingController(
      text: widget.item.score == null ? '' : _number(widget.item.score!),
    );
    _applicability = TextEditingController(
      text: widget.item.applicabilityJustification ?? '',
    );
    _conformity = widget.item.conformityResult;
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
    _scoreFocus.addListener(() {
      if (!_scoreFocus.hasFocus) {
        _saveScore();
      }
    });
    _applicabilityFocus.addListener(() {
      if (!_applicabilityFocus.hasFocus) {
        _saveApplicability();
      }
    });
    for (final controller in [
      _remarks,
      _evidenceSummary,
      _score,
      _applicability,
    ]) {
      controller.addListener(_scheduleSave);
    }
  }

  // Save typed values after a short pause so the calculate guard sees them.
  void _scheduleSave() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _flushEdits);
  }

  void _flushEdits() {
    if (!mounted) {
      return;
    }
    _saveRemarks();
    _saveEvidenceSummary();
    _saveScore();
    _saveApplicability();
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
    if (!_scoreFocus.hasFocus && oldWidget.item.score != widget.item.score) {
      _score.text = widget.item.score == null
          ? ''
          : _number(widget.item.score!);
    }
    if (!_applicabilityFocus.hasFocus &&
        oldWidget.item.applicabilityJustification !=
            widget.item.applicabilityJustification) {
      _applicability.text =
          widget.item.applicabilityJustification ?? '';
    }
    if (oldWidget.item.conformityResult != widget.item.conformityResult) {
      _conformity = widget.item.conformityResult;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _remarks.dispose();
    _evidenceSummary.dispose();
    _score.dispose();
    _applicability.dispose();
    _remarksFocus.dispose();
    _evidenceFocus.dispose();
    _scoreFocus.dispose();
    _applicabilityFocus.dispose();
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

  void _saveScore() {
    final text = _score.text.trim();
    final max = widget.item.criterion.maxScore;
    if (text.isEmpty) {
      if (_scoreError != null) {
        setState(() => _scoreError = null);
        widget.onInvalidChanged?.call(false);
      }
      if (widget.item.score != null) {
        widget.onChanged(FiveSItemUpdate.score(null));
      }
      return;
    }
    final value = double.tryParse(text);
    if (value == null || value < 0 || (max != null && value > max)) {
      setState(
        () => _scoreError = max == null
            ? 'Skor tidak valid.'
            : 'Skor harus 0–${_number(max)}.',
      );
      widget.onInvalidChanged?.call(true);
      return;
    }
    if (_scoreError != null) {
      setState(() => _scoreError = null);
      widget.onInvalidChanged?.call(false);
    }
    if (value != widget.item.score) {
      widget.onChanged(FiveSItemUpdate.score(value));
    }
  }

  void _saveApplicability() {
    final text = _applicability.text.trim();
    if (text == (widget.item.applicabilityJustification ?? '')) {
      return;
    }
    widget.onChanged(
      FiveSItemUpdate.applicability(text.isEmpty ? null : text),
    );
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
          if (widget.stage == FiveSStage.scoring) ...[
            TextFormField(
              controller: _score,
              focusNode: _scoreFocus,
              enabled: !readOnly,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Skor',
                suffixText: maxScore == null
                    ? null
                    : '/ ${_number(maxScore)}',
                errorText: _scoreError,
              ),
              onFieldSubmitted: (_) => _saveScore(),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              key: ValueKey('conformity-${_conformity ?? ''}'),
              initialValue: _conformity,
              decoration: const InputDecoration(
                labelText: 'Hasil kesesuaian',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'conforming',
                  child: Text('Sesuai'),
                ),
                DropdownMenuItem(
                  value: 'partially_conforming',
                  child: Text('Sebagian sesuai'),
                ),
                DropdownMenuItem(
                  value: 'nonconforming',
                  child: Text('Tidak sesuai'),
                ),
                DropdownMenuItem(
                  value: 'not_applicable',
                  child: Text('Tidak berlaku'),
                ),
              ],
              onChanged: readOnly
                  ? null
                  : (value) {
                      setState(() => _conformity = value);
                      if (value != null) {
                        widget.onChanged(
                          FiveSItemUpdate.conformity(value),
                        );
                      }
                    },
            ),
            if (_conformity == 'not_applicable') ...[
              const SizedBox(height: 10),
              TextFormField(
                controller: _applicability,
                focusNode: _applicabilityFocus,
                enabled: !readOnly,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alasan tidak berlaku',
                ),
                onFieldSubmitted: (_) => _saveApplicability(),
              ),
            ],
            const SizedBox(height: 10),
          ],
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
          fontFamily: 'Plus Jakarta Sans',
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
