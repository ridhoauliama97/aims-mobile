import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../data/models/five_s_assessment.dart';

class DomainRail extends StatelessWidget {
  const DomainRail({
    super.key,
    required this.domains,
    required this.activeIndex,
    required this.progressFor,
    required this.onSelected,
  });

  final List<FiveSDomain> domains;
  final int activeIndex;
  final ({int done, int total}) Function(FiveSDomain) progressFor;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: domains.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final domain = domains[index];
          final progress = progressFor(domain);
          final active = index == activeIndex;
          return Semantics(
            button: true,
            selected: active,
            label: '${domain.name}, ${progress.done} dari ${progress.total}',
            child: InkWell(
              onTap: () => onSelected(index),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                width: 112,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? AimsColors.blue.withValues(alpha: 0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: active ? AimsColors.blue : AimsColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${index + 1}',
                          style: const TextStyle(
                            fontFamily: 'IBM Plex Mono',
                            fontSize: 11,
                            color: AimsColors.muted,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${progress.done}/${progress.total}',
                          style: const TextStyle(
                            fontFamily: 'IBM Plex Mono',
                            fontSize: 10,
                            color: AimsColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      domain.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 13,
                        fontWeight: active
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: active ? AimsColors.blue : AimsColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
