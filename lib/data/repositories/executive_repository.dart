import 'dart:typed_data';

import '../../core/http/app_failure.dart';
import '../api/executive_api.dart';
import '../models/executive_summary.dart';

class ExecutiveRepository {
  ExecutiveRepository(this._api);

  final ExecutiveApi _api;

  Future<ExecutiveSummary> summary({
    required String periodStart,
    required String periodEnd,
  }) => mapDioFailure(
    () => _api.summary(periodStart: periodStart, periodEnd: periodEnd),
  );

  Future<Uint8List> pdf({
    required String periodStart,
    required String periodEnd,
  }) => mapDioFailure(
    () => _api.pdf(periodStart: periodStart, periodEnd: periodEnd),
  );
}
