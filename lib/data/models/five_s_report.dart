import 'five_s_assessment.dart';

class FiveSRepeatIssue {
  const FiveSRepeatIssue({
    required this.key,
    required this.description,
    required this.assessmentCount,
  });

  final String key;
  final String description;
  final int assessmentCount;
}

List<FiveSRepeatIssue> findFiveSRepeatIssues(
  List<FiveSAssessment> assessments,
) {
  final descriptions = <String, String>{};
  final counts = <String, int>{};
  for (final assessment in assessments) {
    final seenInAssessment = <String>{};
    for (final item in assessment.items) {
      if (!item.isGap) {
        continue;
      }
      final description = item.criterion.description.trim();
      final criterionNo = item.criterion.criterionNo?.trim() ?? '';
      final key = criterionNo.isNotEmpty
          ? criterionNo
          : (description.isNotEmpty ? description : item.id);
      if (!seenInAssessment.add(key)) {
        continue;
      }
      descriptions.putIfAbsent(key, () => description);
      counts[key] = (counts[key] ?? 0) + 1;
    }
  }
  final issues = [
    for (final entry in counts.entries)
      if (entry.value >= 2)
        FiveSRepeatIssue(
          key: entry.key,
          description: descriptions[entry.key] ?? entry.key,
          assessmentCount: entry.value,
        ),
  ];
  issues.sort(
    (a, b) => b.assessmentCount != a.assessmentCount
        ? b.assessmentCount.compareTo(a.assessmentCount)
        : a.key.compareTo(b.key),
  );
  return issues;
}
