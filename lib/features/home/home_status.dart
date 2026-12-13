import '../../data/models/home_dashboard.dart';
import '../../data/models/mobile_module.dart';

enum HomeStatusBucket { done, active, waiting, other }

class HomeStatusCounts {
  const HomeStatusCounts({
    this.done = 0,
    this.active = 0,
    this.waiting = 0,
    this.other = 0,
  });

  final int done;
  final int active;
  final int waiting;
  final int other;

  int get total => done + active + waiting + other;
}

HomeStatusBucket homeBucketFor(MobileModule module, String status) {
  final done = switch (module) {
    MobileModule.audit => const {'completed', 'closed'},
    MobileModule.fiveS => const {'completed', 'gap_evaluated'},
    MobileModule.p3 => const {'completed'},
    MobileModule.capa => const {'closed'},
  };
  final active = switch (module) {
    MobileModule.audit => const {'in_progress'},
    MobileModule.fiveS => const {
      'in_progress',
      'assessment',
      'score_calculation',
    },
    MobileModule.p3 => const {'in_progress'},
    MobileModule.capa => const {
      'open',
      'root_cause_analysis',
      'action_planned',
      'implementation',
      'rejected',
    },
  };
  final waiting = switch (module) {
    MobileModule.audit || MobileModule.fiveS || MobileModule.p3 => const {
      'submitted',
      'verification',
    },
    MobileModule.capa => const {
      'submitted_for_verification',
      'verification',
    },
  };
  if (done.contains(status)) {
    return HomeStatusBucket.done;
  }
  if (active.contains(status)) {
    return HomeStatusBucket.active;
  }
  if (waiting.contains(status)) {
    return HomeStatusBucket.waiting;
  }
  return HomeStatusBucket.other;
}

HomeStatusCounts countsFor(List<HomeTask> tasks) {
  var done = 0;
  var active = 0;
  var waiting = 0;
  var other = 0;
  for (final task in tasks) {
    switch (homeBucketFor(task.module, task.status)) {
      case HomeStatusBucket.done:
        done += 1;
      case HomeStatusBucket.active:
        active += 1;
      case HomeStatusBucket.waiting:
        waiting += 1;
      case HomeStatusBucket.other:
        other += 1;
    }
  }
  return HomeStatusCounts(
    done: done,
    active: active,
    waiting: waiting,
    other: other,
  );
}
