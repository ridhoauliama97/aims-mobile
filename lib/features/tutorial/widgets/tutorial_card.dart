import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../tutorial_content.dart';

class TutorialCard extends StatelessWidget {
  const TutorialCard({
    super.key,
    required this.step,
    required this.onNext,
    required this.onSkip,
  });

  final TutorialStep step;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        decoration: BoxDecoration(
          color: AimsColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AimsColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              step.counter,
              style: const TextStyle(
                fontFamily: 'IBM Plex Mono',
                fontSize: 11,
                letterSpacing: 0.4,
                color: AimsColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              step.title,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 16,
                height: 22 / 16,
                fontWeight: FontWeight.w700,
                color: AimsColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              step.description,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 13,
                height: 19 / 13,
                color: AimsColors.slate,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(onPressed: onSkip, child: const Text('Lewati')),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: onNext,
                  child: Text(step.isLast ? 'Selesai' : 'Lanjut'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
