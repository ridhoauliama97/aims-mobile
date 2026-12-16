String? templateReadinessIssue(Map<String, dynamic> detail) {
  final version = detail['selected_version'];
  if (version is! Map) {
    return 'Template belum memiliki versi.';
  }
  if (version['status'] != 'published') {
    return 'Template belum diterbitkan.';
  }
  final criteria = version['criteria'];
  if (criteria is! List || criteria.isEmpty) {
    return 'Template belum memiliki kriteria.';
  }
  var incomplete = 0;
  for (final row in criteria.whereType<Map>()) {
    final acceptance = row['acceptance_criteria'];
    final evidenceRequired = row['evidence_required'] == true;
    final guidance = row['evidence_guidance'];
    if (acceptance is! String || acceptance.trim().isEmpty) {
      incomplete += 1;
    } else if (evidenceRequired &&
        (guidance is! String || guidance.trim().isEmpty)) {
      incomplete += 1;
    }
  }
  if (incomplete > 0) {
    return '$incomplete kriteria template belum memiliki kriteria penerimaan atau panduan bukti.';
  }
  return null;
}
