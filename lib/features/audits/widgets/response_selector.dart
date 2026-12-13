import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

class ResponseSelector extends StatelessWidget {
  const ResponseSelector({
    super.key,
    required this.value,
    required this.onSelected,
    this.enabled = true,
  });

  final String? value;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ResponseButton(
            label: 'Sesuai',
            icon: Icons.check,
            color: AimsColors.comply,
            selected: value == 'comply',
            enabled: enabled,
            onTap: () => onSelected('comply'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ResponseButton(
            label: 'Tidak sesuai',
            icon: Icons.close,
            color: AimsColors.nonComply,
            selected: value == 'non_comply',
            enabled: enabled,
            onTap: () => onSelected('non_comply'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ResponseButton(
            label: 'N/A',
            icon: Icons.remove,
            color: AimsColors.notApplicable,
            selected: value == 'not_applicable',
            enabled: enabled,
            onTap: () => onSelected('not_applicable'),
          ),
        ),
      ],
    );
  }
}

class _ResponseButton extends StatelessWidget {
  const _ResponseButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : color;
    return Material(
      color: selected ? color : AimsColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color, width: selected ? 1.5 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(height: 3),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
