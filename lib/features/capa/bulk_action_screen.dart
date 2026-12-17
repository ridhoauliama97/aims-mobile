import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/sticky_action_bar.dart';
import '../../data/models/bulk_action.dart';
import '../../data/models/capa_summary.dart';
import '../../data/models/finding.dart';
import '../auth/permissions.dart';
import '../home/home_providers.dart';
import '../session/session_controller.dart';
import 'capa_list_controller.dart';
import 'finding_list_view.dart';

const _cancellableFindingStatuses = {'open', 'assigned'};
const _cancellableCapaStatuses = {
  'open',
  'root_cause_analysis',
  'action_planned',
};

class BulkActionScreen extends ConsumerStatefulWidget {
  const BulkActionScreen({super.key});

  @override
  ConsumerState<BulkActionScreen> createState() => _BulkActionScreenState();
}

class _BulkActionScreenState extends ConsumerState<BulkActionScreen> {
  final _reason = TextEditingController();
  final _selectedFindings = <String>{};
  final _selectedCapas = <String>{};
  bool _submitting = false;
  String? _reasonError;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _reasonError = 'Alasan pembatalan wajib diisi.');
      return;
    }
    if (reason.length > 2000) {
      setState(() => _reasonError = 'Alasan maksimal 2000 karakter.');
      return;
    }
    final findingIds = _selectedFindings.toList(growable: false);
    final capaIds = _selectedCapas.toList(growable: false);
    final total = findingIds.length + capaIds.length;
    if (total == 0) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Batalkan $total item?'),
        content: const Text(
          'Setiap item diproses sesuai aturan workflow, pemisahan tugas, dan audit trail. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('bulk-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _submitting = true);
    try {
      final repository = ref.read(bulkActionRepositoryProvider);
      final results = <BulkItemResult>[];
      if (findingIds.isNotEmpty) {
        final response = await repository.cancelFindings(
          ids: findingIds,
          reason: reason,
        );
        results.addAll(response.results);
      }
      if (capaIds.isNotEmpty) {
        final response = await repository.cancelCapas(
          ids: capaIds,
          reason: reason,
        );
        results.addAll(response.results);
      }
      if (!mounted) {
        return;
      }
      final succeeded = results.where((result) => result.ok).length;
      final failed = results.length - succeeded;
      setState(() {
        _submitting = false;
        _selectedFindings.clear();
        _selectedCapas.clear();
        _reason.clear();
        _reasonError = null;
      });
      ref.invalidate(findingListProvider);
      ref.invalidate(capaListControllerProvider);
      ref.invalidate(homeDashboardProvider);
      await showDialog<void>(
        context: context,
        builder: (_) => _BulkResultDialog(
          succeeded: succeeded,
          failed: failed,
          results: results,
        ),
      );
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
            content: Text('Aksi massal gagal diproses.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Widget _findingsContent(
    AsyncValue<List<Finding>>? value,
    List<Finding> candidates,
  ) {
    if (value == null) {
      return const SizedBox.shrink();
    }
    if (value.isLoading && !value.hasValue) {
      return const LinearProgressIndicator();
    }
    if (value.hasError) {
      return Row(
        children: [
          const Expanded(child: Text('Gagal memuat temuan.')),
          TextButton(
            onPressed: () => ref.invalidate(findingListProvider),
            child: const Text('Coba lagi'),
          ),
        ],
      );
    }
    if (candidates.isEmpty) {
      return const Text(
        'Tidak ada temuan yang dapat dibatalkan.',
        style: TextStyle(color: AimsColors.muted),
      );
    }
    return Column(
      children: [
        for (final finding in candidates)
          CheckboxListTile(
            key: Key('bulk-finding-${finding.id}'),
            value: _selectedFindings.contains(finding.id),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(finding.findingNo ?? finding.title),
            subtitle: Text(finding.title),
            onChanged: (checked) {
              setState(() {
                if (checked == true) {
                  _selectedFindings.add(finding.id);
                } else {
                  _selectedFindings.remove(finding.id);
                }
              });
            },
          ),
      ],
    );
  }

  Widget _capasContent(
    AsyncValue<CapaListState>? value,
    List<CapaSummary> candidates,
  ) {
    if (value == null) {
      return const SizedBox.shrink();
    }
    if (value.isLoading && !value.hasValue) {
      return const LinearProgressIndicator();
    }
    if (value.hasError && !value.hasValue) {
      return Row(
        children: [
          const Expanded(child: Text('Gagal memuat CAPA.')),
          TextButton(
            onPressed: () =>
                ref.read(capaListControllerProvider.notifier).refresh(),
            child: const Text('Coba lagi'),
          ),
        ],
      );
    }
    if (candidates.isEmpty) {
      return const Text(
        'Tidak ada CAPA yang dapat dibatalkan.',
        style: TextStyle(color: AimsColors.muted),
      );
    }
    return Column(
      children: [
        for (final capa in candidates)
          CheckboxListTile(
            key: Key('bulk-capa-${capa.id}'),
            value: _selectedCapas.contains(capa.id),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(capa.actionNo),
            subtitle: Text(capa.title),
            onChanged: (checked) {
              setState(() {
                if (checked == true) {
                  _selectedCapas.add(capa.id);
                } else {
                  _selectedCapas.remove(capa.id);
                }
              });
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    final canFindings = profile != null && can(profile, 'findings:cancel');
    final canCapas =
        profile != null && can(profile, 'corrective_actions:cancel');
    if (!canFindings && !canCapas) {
      return Scaffold(
        appBar: AppBar(title: const Text('Aksi Massal')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses aksi massal.'),
        ),
      );
    }
    final findingsValue = canFindings ? ref.watch(findingListProvider) : null;
    final capaValue = canCapas ? ref.watch(capaListControllerProvider) : null;
    final findingCandidates = canFindings
        ? (findingsValue?.value ?? const <Finding>[])
              .where(
                (finding) =>
                    _cancellableFindingStatuses.contains(finding.status),
              )
              .toList(growable: false)
        : const <Finding>[];
    final capaCandidates = canCapas
        ? (capaValue?.value?.items ?? const <CapaSummary>[])
              .where((capa) => _cancellableCapaStatuses.contains(capa.status))
              .toList(growable: false)
        : const <CapaSummary>[];
    final totalSelected = _selectedFindings.length + _selectedCapas.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Aksi Massal')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Text(
                  'Pilih item yang dapat dibatalkan. Aturan workflow, pemisahan tugas, dan audit trail tetap berlaku untuk setiap item.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (canFindings) ...[
                  DashboardSection(
                    title: 'Temuan dapat dibatalkan',
                    child: _findingsContent(findingsValue, findingCandidates),
                  ),
                  const SizedBox(height: 4),
                ],
                if (canCapas) ...[
                  DashboardSection(
                    title: 'CAPA dapat dibatalkan',
                    child: _capasContent(capaValue, capaCandidates),
                  ),
                  const SizedBox(height: 4),
                ],
                TextField(
                  key: const Key('bulk-reason'),
                  controller: _reason,
                  maxLines: 3,
                  maxLength: 2000,
                  onChanged: (_) {
                    if (_reasonError != null) {
                      setState(() => _reasonError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Alasan pembatalan',
                    hintText: 'Wajib diisi',
                    counterText: '',
                    errorText: _reasonError,
                  ),
                ),
              ],
            ),
          ),
          StickyActionBar(
            child: FilledButton(
              key: const Key('bulk-submit'),
              onPressed: totalSelected == 0 || _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('Batalkan terpilih ($totalSelected)'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BulkResultDialog extends StatelessWidget {
  const _BulkResultDialog({
    required this.succeeded,
    required this.failed,
    required this.results,
  });

  final int succeeded;
  final int failed;
  final List<BulkItemResult> results;

  @override
  Widget build(BuildContext context) {
    final failures = results.where((result) => !result.ok).toList();
    return AlertDialog(
      key: const Key('bulk-result-dialog'),
      title: const Text('Hasil aksi massal'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Berhasil: $succeeded'),
            Text('Gagal: $failed'),
            if (failures.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final failure in failures)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${failure.id}: ${failure.message ?? failure.code ?? 'Gagal'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AimsColors.nonComply,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}
