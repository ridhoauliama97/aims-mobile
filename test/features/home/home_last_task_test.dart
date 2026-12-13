import 'package:aims_mobile/data/models/mobile_module.dart';
import 'package:aims_mobile/features/home/home_last_task.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('previous working day skips weekends', () {
    expect(previousWorkingDay(DateTime(2026, 12, 13)), DateTime(2026, 12, 11));
    expect(previousWorkingDay(DateTime(2026, 12, 12)), DateTime(2026, 12, 11));
    expect(previousWorkingDay(DateTime(2026, 12, 14)), DateTime(2026, 12, 11));
    expect(previousWorkingDay(DateTime(2026, 12, 16)), DateTime(2026, 12, 15));
  });

  test('latest task uses the local day and time, ties by module order', () {
    final day = DateTime(2026, 12, 11);
    final tasks = [
      homeTaskFixture(
        module: MobileModule.audit,
        title: 'A',
        updatedAt: DateTime(2026, 12, 11, 9, 50),
      ),
      homeTaskFixture(
        module: MobileModule.capa,
        title: 'C',
        updatedAt: DateTime(2026, 12, 11, 20, 41),
      ),
      homeTaskFixture(
        module: MobileModule.p3,
        title: 'P',
        updatedAt: DateTime(2026, 12, 10, 22),
      ),
      homeTaskFixture(
        module: MobileModule.fiveS,
        title: 'F',
        updatedAt: DateTime(2026, 12, 11, 20, 41),
      ),
    ];
    expect(latestTaskOn(tasks, day)!.title, 'F');
  });

  test('returns null when nothing was updated on the day', () {
    expect(
      latestTaskOn([
        homeTaskFixture(updatedAt: DateTime(2026, 12, 10, 22)),
      ], DateTime(2026, 12, 11)),
      isNull,
    );
  });
}
