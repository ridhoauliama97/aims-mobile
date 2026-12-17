import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class NotificationCountBadge extends StatelessWidget {
  const NotificationCountBadge({
    super.key,
    required this.count,
    this.showNotch = false,
  });

  final int count;
  final bool showNotch;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) {
      return const SizedBox.shrink();
    }
    final label = count > 99 ? '99+' : '$count';
    return Semantics(
      label: '$count notifikasi belum dibaca',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showNotch) ...[
              Container(
                width: 4,
                height: 22,
                decoration: const BoxDecoration(
                  color: AimsColors.nonComply,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(2),
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Container(
              constraints: const BoxConstraints(minWidth: 22),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AimsColors.nonComply,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
