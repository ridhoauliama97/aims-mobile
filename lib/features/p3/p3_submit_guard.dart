import '../../data/models/p3_assessment.dart';

class P3SubmitIssue {
  const P3SubmitIssue({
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

List<P3SubmitIssue> p3SubmitIssues(P3Assessment assessment) {
  final issues = <P3SubmitIssue>[];
  for (final item in assessment.items) {
    final criterion = item.criterion;
    if (criterion.criterionNo == null && criterion.description.isEmpty) {
      continue;
    }
    final domains = assessment.domains.where(
      (domain) => domain.id == item.domainId,
    );
    final domainName = domains.isEmpty ? '-' : domains.first.name;

    void add(String message) {
      issues.add(
        P3SubmitIssue(
          itemId: item.id,
          domainName: domainName,
          criterionNo: criterion.criterionNo,
          message: message,
        ),
      );
    }

    if (item.conformityResult == 'not_applicable') {
      if (item.applicabilityJustification?.trim().isEmpty ?? true) {
        add('Alasan tidak berlaku belum diisi.');
      }
      continue;
    }
    if (criterion.isRequired && item.score == null) {
      add('Skor belum diisi.');
    }
    if (criterion.isRequired &&
        (item.conformityResult == null ||
            item.conformityResult!.trim().isEmpty)) {
      add('Hasil kesesuaian belum dipilih.');
    }
    if (const ['partially_conforming', 'nonconforming'].contains(
          item.conformityResult,
        ) &&
        (item.remarks?.trim().isEmpty ?? true)) {
      add('Catatan untuk hasil sebagian/tidak sesuai belum diisi.');
    }
    if (criterion.evidenceRequired &&
        (item.evidenceCount == 0 ||
            (item.objectiveEvidenceSummary?.trim().isEmpty ?? true))) {
      add('Bukti foto/ringkasan bukti belum lengkap.');
    }
  }
  return issues;
}
