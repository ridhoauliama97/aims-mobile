const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatDate(DateTime date) => '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

String formatDateTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${formatDate(date)} $hour:$minute';
}

String formatDateRange(DateTime? start, DateTime? end) {
  if (start == null && end == null) {
    return 'Jadwal belum ditetapkan';
  }
  if (start == null) {
    return 's.d. ${formatDate(end!)}';
  }
  if (end == null) {
    return formatDate(start);
  }
  return '${formatDate(start)} – ${formatDate(end)}';
}
