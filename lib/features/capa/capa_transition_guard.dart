import '../../data/models/capa_detail.dart';

class CapaPlanIssue {
  const CapaPlanIssue({required this.message});

  final String message;
}

List<CapaPlanIssue> capaPlanIssues(CapaDetail detail) {
  final issues = <CapaPlanIssue>[];
  if (detail.dueDate == null) {
    issues.add(
      const CapaPlanIssue(message: 'Jatuh tempo belum ditetapkan.'),
    );
  }
  if (!detail.rootCauses.any((cause) => cause.isPrimary)) {
    issues.add(
      const CapaPlanIssue(message: 'Penyebab utama belum ditentukan.'),
    );
  }
  return issues;
}
