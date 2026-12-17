import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/audit_program.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class AuditProgramsScreen extends ConsumerStatefulWidget {
  const AuditProgramsScreen({super.key});

  @override
  ConsumerState<AuditProgramsScreen> createState() =>
      _AuditProgramsScreenState();
}

class _AuditProgramsScreenState extends ConsumerState<AuditProgramsScreen> {
  String? _busyId;

  Future<void> _changeStatus(AuditProgram program, String status) async {
    if (_busyId != null) {
      return;
    }
    final activating = status == 'active';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          activating ? 'Aktifkan program audit?' : 'Tutup program audit?',
        ),
        content: Text(
          activating
              ? 'Program "${program.name}" akan disetujui dan aktif untuk periode ${formatDateRange(program.periodStart, program.periodEnd)}.'
              : 'Program "${program.name}" akan ditutup dan tidak dapat dipakai untuk rencana audit baru.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(activating ? 'Aktifkan' : 'Tutup'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _busyId = program.id);
    try {
      await ref
          .read(auditProgramRepositoryProvider)
          .updateStatus(program.id, status);
      ref.invalidate(auditProgramListProvider);
      ref.invalidate(auditProgramsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              activating ? 'Program audit diaktifkan.' : 'Program audit ditutup.',
            ),
          ),
        );
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text(failure.message),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text('Gagal mengubah status program.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    final canRead = profile == null || can(profile, 'audit_programs:read');
    if (!canRead) {
      return Scaffold(
        appBar: AppBar(title: const Text('Program Audit')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses program audit.'),
        ),
      );
    }
    final canUpdate = profile != null && can(profile, 'audit_programs:update');
    final units = ref.watch(organizationUnitsProvider).value ?? const {};
    final value = ref.watch(auditProgramListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Program Audit'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(auditProgramListProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<List<AuditProgram>>(
        value: value,
        onRetry: () => ref.invalidate(auditProgramListProvider),
        builder: (programs) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(auditProgramListProvider);
              try {
                await ref.read(auditProgramListProvider.future);
              } catch (_) {
                // The error state is rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                if (programs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Text(
                      'Belum ada program audit.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AimsColors.muted),
                    ),
                  )
                else
                  for (final program in programs)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    program.code,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                                ),
                                StatusBadge(status: program.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              program.name,
                              style: Theme.of(
                                context,
                              ).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatDateRange(
                                program.periodStart,
                                program.periodEnd,
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (program.organizationUnitId != null &&
                                units[program.organizationUnitId!] != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Unit: ${units[program.organizationUnitId!]}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AimsColors.muted,
                                ),
                              ),
                            ],
                            if (program.programmeObjectives != null &&
                                program.programmeObjectives!.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Tujuan: ${program.programmeObjectives!}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                            if (program.auditMethods != null &&
                                program.auditMethods!.trim().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Metode: ${program.auditMethods!}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AimsColors.muted,
                                ),
                              ),
                            ],
                            if (canUpdate &&
                                (program.canActivate || program.canClose)) ...[
                              const SizedBox(height: 10),
                              if (program.canActivate)
                                FilledButton.icon(
                                  key: Key('audit-program-activate-${program.id}'),
                                  onPressed: _busyId == null
                                      ? () => _changeStatus(program, 'active')
                                      : null,
                                  icon: const Icon(Icons.check_circle_outline),
                                  label: const Text('Aktifkan program'),
                                ),
                              if (program.canClose)
                                OutlinedButton.icon(
                                  key: Key('audit-program-close-${program.id}'),
                                  onPressed: _busyId == null
                                      ? () => _changeStatus(program, 'closed')
                                      : null,
                                  icon: const Icon(Icons.lock_outline),
                                  label: const Text('Tutup program'),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
