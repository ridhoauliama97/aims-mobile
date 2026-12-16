import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/format/date_format.dart';
import '../../../data/models/capa_detail.dart';

class CapaPlanForm extends StatefulWidget {
  const CapaPlanForm({
    super.key,
    required this.detail,
    required this.editable,
    required this.onChanged,
  });

  final CapaDetail detail;
  final bool editable;
  final ValueChanged<CapaFieldUpdate> onChanged;

  @override
  State<CapaPlanForm> createState() => _CapaPlanFormState();
}

class _CapaPlanFormState extends State<CapaPlanForm> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _actionType;
  final _titleFocus = FocusNode();
  final _descriptionFocus = FocusNode();
  final _actionTypeFocus = FocusNode();
  Timer? _debounce;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.detail.title);
    _description = TextEditingController(
      text: widget.detail.description ?? '',
    );
    _actionType = TextEditingController(text: widget.detail.actionType ?? '');
    _titleFocus.addListener(() {
      if (!_titleFocus.hasFocus) {
        _saveTitle();
      }
    });
    _descriptionFocus.addListener(() {
      if (!_descriptionFocus.hasFocus) {
        _saveDescription();
      }
    });
    _actionTypeFocus.addListener(() {
      if (!_actionTypeFocus.hasFocus) {
        _saveActionType();
      }
    });
    for (final controller in [_title, _description, _actionType]) {
      controller.addListener(_scheduleSave);
    }
  }

  @override
  void didUpdateWidget(covariant CapaPlanForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_titleFocus.hasFocus && oldWidget.detail.title != widget.detail.title) {
      _title.text = widget.detail.title;
    }
    if (!_descriptionFocus.hasFocus &&
        oldWidget.detail.description != widget.detail.description) {
      _description.text = widget.detail.description ?? '';
    }
    if (!_actionTypeFocus.hasFocus &&
        oldWidget.detail.actionType != widget.detail.actionType) {
      _actionType.text = widget.detail.actionType ?? '';
    }
  }

  @override
  void dispose() {
    final pending = _debounce?.isActive ?? false;
    _debounce?.cancel();
    if (pending) {
      _emitPending();
    }
    _title.dispose();
    _description.dispose();
    _actionType.dispose();
    _titleFocus.dispose();
    _descriptionFocus.dispose();
    _actionTypeFocus.dispose();
    super.dispose();
  }

  void _scheduleSave() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _flushEdits);
  }

  void _flushEdits() {
    if (!mounted) {
      return;
    }
    _saveTitle();
    _saveDescription();
    _saveActionType();
  }

  void _emitPending() {
    final title = _title.text.trim();
    if (title.isNotEmpty && title != widget.detail.title) {
      widget.onChanged(CapaFieldUpdate.title(title));
    }
    final description = _description.text.trim();
    final descriptionValue = description.isEmpty ? null : description;
    if (descriptionValue != widget.detail.description) {
      widget.onChanged(CapaFieldUpdate.description(descriptionValue));
    }
    final actionType = _actionType.text.trim();
    final actionTypeValue = actionType.isEmpty ? null : actionType;
    if (actionTypeValue != widget.detail.actionType) {
      widget.onChanged(CapaFieldUpdate.actionType(actionTypeValue));
    }
  }

  void _saveTitle() {
    final text = _title.text.trim();
    if (text.isEmpty) {
      setState(() => _titleError = 'Judul wajib diisi.');
      return;
    }
    if (_titleError != null) {
      setState(() => _titleError = null);
    }
    if (text != widget.detail.title) {
      widget.onChanged(CapaFieldUpdate.title(text));
    }
  }

  void _saveDescription() {
    final text = _description.text.trim();
    final value = text.isEmpty ? null : text;
    if (value != widget.detail.description) {
      widget.onChanged(CapaFieldUpdate.description(value));
    }
  }

  void _saveActionType() {
    final text = _actionType.text.trim();
    final value = text.isEmpty ? null : text;
    if (value != widget.detail.actionType) {
      widget.onChanged(CapaFieldUpdate.actionType(value));
    }
  }

  Future<void> _pickPlannedStart() async {
    if (!widget.editable) {
      return;
    }
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.detail.plannedStart ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) {
      return;
    }
    widget.onChanged(CapaFieldUpdate.plannedStart(picked));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _title,
          focusNode: _titleFocus,
          enabled: widget.editable,
          decoration: InputDecoration(
            labelText: 'Judul tindakan',
            errorText: _titleError,
          ),
          onFieldSubmitted: (_) => _saveTitle(),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _description,
          focusNode: _descriptionFocus,
          enabled: widget.editable,
          maxLines: 2,
          textInputAction: TextInputAction.newline,
          decoration: const InputDecoration(labelText: 'Uraian tindakan'),
          onFieldSubmitted: (_) => _saveDescription(),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _actionType,
          focusNode: _actionTypeFocus,
          enabled: widget.editable,
          decoration: const InputDecoration(
            labelText: 'Jenis tindakan',
          ),
          onFieldSubmitted: (_) => _saveActionType(),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: widget.editable ? _pickPlannedStart : null,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Rencana mulai',
              suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
            ),
            child: Text(
              widget.detail.plannedStart == null
                  ? 'Belum ditetapkan'
                  : formatDate(widget.detail.plannedStart!),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: widget.detail.effectivenessReviewRequired,
            onChanged: widget.editable
                ? (value) => widget.onChanged(
                    CapaFieldUpdate.effectivenessReviewRequired(value),
                  )
                : null,
            title: const Text('Perlu review efektivitas'),
            subtitle: const Text(
              'Verifikator mencatat review efektivitas sebelum menutup CAPA.',
            ),
          ),
        ),
      ],
    );
  }
}
