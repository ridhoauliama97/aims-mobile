import '../../data/models/five_s_assessment.dart';

class FiveSCalculateIssue {
  const FiveSCalculateIssue({
    required this.itemId,
    required this.domainName,
    required this.criterionNo,
    required this.message,
  });

  final String itemId;
  final String domainName;
  final String? criterionNo;
  final String message;
}

List<FiveSCalculateIssue> calculateIssues(FiveSAssessment assessment) {
  final domainNames = {
    for (final domain in assessment.domains) domain.id: domain.name,
  };
  final issues = <FiveSCalculateIssue>[];

  for (final item in assessment.items) {
    final criterion = item.criterion;
    final domain = domainNames[item.domainId] ?? '5S';
    final conformity = item.conformityResult;
    final justification = item.applicabilityJustification?.trim() ?? '';
    final remarks = item.remarks?.trim() ?? '';
    final evidenceSummary = item.objectiveEvidenceSummary?.trim() ?? '';

    void add(String message) {
      issues.add(
        FiveSCalculateIssue(
          itemId: item.id,
          domainName: domain,
          criterionNo: criterion.criterionNo,
          message: message,
        ),
      );
    }

    if (criterion.isRequired &&
        conformity != 'not_applicable' &&
        item.score == null) {
      add('Skor belum diisi');
    }
    if (criterion.isRequired && conformity == null) {
      add('Hasil kesesuaian belum diisi');
    }
    if (conformity == 'not_applicable' && justification.isEmpty) {
      add('Alasan tidak berlaku belum diisi');
    }
    if ((conformity == 'partially_conforming' ||
            conformity == 'nonconforming') &&
        remarks.isEmpty) {
      add('Catatan pengamatan belum diisi');
    }
    if (criterion.evidenceRequired &&
        conformity != 'not_applicable' &&
        (item.evidenceCount == 0 || evidenceSummary.isEmpty)) {
      add('Bukti foto/ringkasan bukti belum lengkap');
    }
  }

  return issues;
}
