import 'package:aims_mobile/data/repositories/lookup_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('loads and caches audit programs', () async {
    final api = FakeLookupApi()
      ..auditProgramsResult = {'p1': 'Program Audit 2026'};
    final repository = LookupRepository(api);
    expect(await repository.auditPrograms(), {'p1': 'Program Audit 2026'});
    expect(await repository.auditPrograms(), {'p1': 'Program Audit 2026'});
    expect(api.auditProgramCalls, 1);
  });
}
