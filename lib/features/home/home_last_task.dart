import '../../data/models/home_dashboard.dart';
import '../../data/models/mobile_module.dart';

DateTime previousWorkingDay(DateTime today) {
  var day = DateTime(
    today.year,
    today.month,
    today.day,
  ).subtract(const Duration(days: 1));
  while (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
    day = day.subtract(const Duration(days: 1));
  }
  return day;
}

int _moduleOrder(MobileModule module) => switch (module) {
  MobileModule.audit => 0,
  MobileModule.fiveS => 1,
  MobileModule.p3 => 2,
  MobileModule.capa => 3,
};

HomeTask? latestTaskOn(List<HomeTask> tasks, DateTime localDay) {
  HomeTask? best;
  DateTime? bestAt;
  for (final task in tasks) {
    final updated = task.updatedAt?.toLocal();
    if (updated == null ||
        updated.year != localDay.year ||
        updated.month != localDay.month ||
        updated.day != localDay.day) {
      continue;
    }
    if (best == null ||
        updated.isAfter(bestAt!) ||
        (updated.isAtSameMomentAs(bestAt) &&
            _moduleOrder(task.module) < _moduleOrder(best.module))) {
      best = task;
      bestAt = updated;
    }
  }
  return best;
}
