import 'package:material_ui/material_ui.dart';

import '../../../core/format/date_format.dart';
import '../../../data/models/capa_detail.dart';

Future<({DateTime dueDate, String reason})?> showCapaDueDateDialog(
  BuildContext context, {
  DateTime? current,
}) async {
  final now = DateTime.now();
  var picked = current ?? now;
  var reasonText = '';
  String? error;

  final result = await showDialog<({DateTime dueDate, String reason})>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Ubah jatuh tempo'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () async {
                  final selected = await showDatePicker(
                    context: context,
                    initialDate: picked,
                    firstDate: DateTime(now.year - 1),
                    lastDate: DateTime(now.year + 5),
                  );
                  if (selected != null) {
                    setState(() => picked = selected);
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Jatuh tempo baru',
                    suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                  ),
                  child: Text(formatDate(picked)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                maxLines: 2,
                onChanged: (value) {
                  reasonText = value;
                  if (error != null) {
                    setState(() => error = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Alasan perubahan',
                  errorText: error,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final text = reasonText.trim();
              if (text.isEmpty) {
                setState(() => error = 'Alasan wajib diisi.');
                return;
              }
              Navigator.of(dialogContext).pop((
                dueDate: picked,
                reason: text,
              ));
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
  return result;
}

List<Widget> capaDueDateHistoryWidgets(List<CapaDueDateChange> history) {
  return [
    for (final change in history)
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          '${change.previousDueDate == null ? '-' : formatDate(change.previousDueDate!)}'
          ' → ${change.newDueDate == null ? '-' : formatDate(change.newDueDate!)}'
          ' · ${change.reason}'
          '${change.changedAt == null ? '' : ' · ${formatDate(change.changedAt!)}'}',
          style: const TextStyle(fontSize: 12),
        ),
      ),
  ];
}
