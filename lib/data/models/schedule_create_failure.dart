class ScheduleCreateFailure implements Exception {
  const ScheduleCreateFailure({required this.scheduleId, required this.cause});

  final String scheduleId;
  final Object cause;

  @override
  String toString() => 'Schedule $scheduleId failed to schedule: $cause';
}
