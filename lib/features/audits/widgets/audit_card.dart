import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/format/date_format.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/audit_plan.dart';

class AuditCard extends StatelessWidget {
  const AuditCard({
    super.key,
    required this.plan,
    required this.isLead,
    required this.onTap,
    this.showMemberChip = true,
    this.needsVerification = false,
  });

  final AuditPlanSummary plan;
  final bool isLead;
  final bool showMemberChip;
  final bool needsVerification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3, color: statusColor(plan.status)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (needsVerification) ...[
                      Container(
                        padding: const EdgeInsets.only(left: 8),
                        decoration: const BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: AimsColors.pending,
                              width: 3,
                            ),
                          ),
                        ),
                        child: Text(
                          'Perlu diselesaikan',
                          style: textTheme.labelSmall?.copyWith(
                            color: AimsColors.pending,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            plan.planNo,
                            style: textTheme.labelSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: plan.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      plan.title,
                      style: textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.event_outlined,
                          size: 15,
                          color: AimsColors.muted,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            formatDateRange(plan.plannedStart, plan.plannedEnd),
                            style: textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isLead || showMemberChip) ...[
                          const SizedBox(width: 8),
                          _RoleChip(
                            label: isLead ? 'Lead' : 'Anggota',
                            emphasized: isLead,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.label, required this.emphasized});

  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final color = emphasized ? AimsColors.navy : AimsColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
