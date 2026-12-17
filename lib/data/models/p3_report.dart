import 'p3_assessment.dart';

class P3RepeatGap {
  const P3RepeatGap({
    required this.key,
    required this.description,
    required this.assessmentCount,
  });

  final String key;
  final String description;
  final int assessmentCount;
}

List<P3RepeatGap> findP3RepeatGaps(List<P3Assessment> assessments) {
  final descriptions = <String, String>{};
  final counts = <String, int>{};
  for (final assessment in assessments) {
    final seen = <String>{};
    for (final item in assessment.items) {
      if (!item.isGap) {
        continue;
      }
      final description = item.criterion.description.trim();
      final criterionNo = item.criterion.criterionNo?.trim() ?? '';
      final key = criterionNo.isNotEmpty
          ? criterionNo
          : (description.isNotEmpty ? description : item.id);
      if (!seen.add(key)) {
        continue;
      }
      descriptions.putIfAbsent(key, () => description);
      counts[key] = (counts[key] ?? 0) + 1;
    }
  }
  final gaps = [
    for (final entry in counts.entries)
      if (entry.value >= 2)
        P3RepeatGap(
          key: entry.key,
          description: descriptions[entry.key] ?? entry.key,
          assessmentCount: entry.value,
        ),
  ];
  gaps.sort(
    (a, b) => b.assessmentCount != a.assessmentCount
        ? b.assessmentCount.compareTo(a.assessmentCount)
        : a.key.compareTo(b.key),
  );
  return gaps;
}
