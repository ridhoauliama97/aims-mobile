import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/models/home_work.dart';
import '../../../data/models/user_profile.dart';
import '../../../app/theme.dart';
import '../../../core/format/date_format.dart';
import '../../session/session_controller.dart';
import '../home_personal.dart';
import '../home_providers.dart';
import '../module_access.dart';

class HomeUniversalSections extends ConsumerWidget {
  const HomeUniversalSections({
    super.key,
    this.showSummary = true,
    this.showTarget = true,
    this.onReturned,
    this.fallbackTaskCount = 0,
  });

  final bool showSummary;
  final bool showTarget;
  final Future<void> Function()? onReturned;
  final int fallbackTaskCount;

  Future<void> _open(
    BuildContext context,
    WidgetRef ref, {
    required String label,
    required String? route,
  }) async {
    final modules = ref.read(accessibleModulesProvider);
    if (route != null &&
        route.startsWith('/capa') &&
        !modules.contains(MobileModule.capa)) {
      route = null;
    }
    if (route == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Buka transaksi ini di web AIMS.')),
      );
      return;
    }
    await ref.read(homePersonalProvider.notifier).recordRecent(label, route);
    if (!context.mounted) {
      return;
    }
    await context.push<void>(route);
    await onReturned?.call();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final work = ref.watch(homeWorkProvider);
    final personal = ref.watch(homePersonalProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        work.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => _Card(
            key: const ValueKey('home-work-error'),
            title: 'Pekerjaan Saya',
            child: Row(
              children: [
                const Expanded(child: Text('Tidak dapat memuat ringkasan kerja.')),
                TextButton(
                  onPressed: () => ref.invalidate(homeWorkProvider),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
          data: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showSummary) ...[
                _SummaryTiles(
                  data: data,
                  fallbackTaskCount: fallbackTaskCount,
                  onOpen: (route) => _open(
                    context,
                    ref,
                    label: 'CAPA',
                    route: route,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              _NotificationsCard(
                data: data,
                onOpen: (label, route) =>
                    _open(context, ref, label: label, route: route),
              ),
              const SizedBox(height: 14),
              _ApprovalsCard(
                data: data,
                onOpen: (label, route) =>
                    _open(context, ref, label: label, route: route),
              ),
              const SizedBox(height: 14),
              if (showTarget) ...[
                _TargetCard(data: data),
                const SizedBox(height: 14),
              ],
              _CasesCard(
                data: data,
                onOpen: (label, route) =>
                    _open(context, ref, label: label, route: route),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _RecentPinnedCard(
          state: personal ?? const HomePersonalState(),
          onOpen: (link) =>
              _open(context, ref, label: link.label, route: link.route),
          onTogglePin: (link) => ref
              .read(homePersonalProvider.notifier)
              .togglePin(link.label, link.route),
        ),
        const SizedBox(height: 14),
        const _QuickCaptureCard(),
        const SizedBox(height: 14),
        const _HelpCard(),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AimsColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AimsColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({
    required this.data,
    required this.onOpen,
    this.fallbackTaskCount = 0,
  });

  final HomeWork data;
  final ValueChanged<String> onOpen;
  final int fallbackTaskCount;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (
        'Tugas Saya',
        data.summary.myTasks > 0 ? data.summary.myTasks : fallbackTaskCount,
        'home-tile-tasks',
      ),
      ('Terlambat', data.summary.overdue, 'home-tile-overdue'),
      ('SLA Risk', data.summary.slaRisk, 'home-tile-sla'),
      ('Persetujuan', data.summary.myApprovals, 'home-tile-approval'),
      ('Pengecualian', data.summary.exceptions, 'home-tile-exception'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final tile in tiles)
              SizedBox(
                width: width,
                child: Material(
                  color: AimsColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: AimsColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey(tile.$3),
                    onTap: () => onOpen('/capa'),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tile.$1,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${tile.$2}',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _NotificationsCard extends StatelessWidget {
  const _NotificationsCard({required this.data, required this.onOpen});

  final HomeWork data;
  final void Function(String label, String? route) onOpen;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, int, String?)>[];
    if (data.approvals.total > 0) {
      rows.add((
        'Persetujuan menunggu',
        data.approvals.total,
        data.approvals.items.isEmpty ? null : data.approvals.items.first.route,
      ));
    }
    if (data.summary.overdue > 0) {
      final first = data.tasks.where((task) => task.overdue).firstOrNull;
      rows.add(('Tugas terlambat', data.summary.overdue, first?.route));
    }
    if (data.summary.slaRisk > 0) {
      final first = data.slaRiskTasks.firstOrNull ??
          data.tasks.where((task) => task.slaRisk).firstOrNull;
      rows.add(('Tugas mendekati SLA', data.summary.slaRisk, first?.route));
    }
    for (final category in data.exceptions.categories) {
      if (category.count > 0) {
        final item = category.items.isEmpty ? null : category.items.first;
        rows.add((
          category.label,
          category.count,
          item == null ? null : _routeForException(item),
        ));
      }
    }
    return _Card(
      key: const ValueKey('home-notifications'),
      title: 'Notifikasi',
      child: rows.isEmpty
          ? const Text(
              'Tidak ada notifikasi.',
              style: TextStyle(fontSize: 13, color: AimsColors.muted),
            )
          : Column(
              children: [
                for (final row in rows)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.notifications_none,
                      size: 18,
                      color: AimsColors.navy,
                    ),
                    title: Text(row.$1),
                    trailing: Text(
                      '${row.$2}',
                      style: const TextStyle(
                        fontFamily: 'IBM Plex Mono',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => onOpen(row.$1, row.$3),
                  ),
              ],
            ),
    );
  }
}

class _ApprovalsCard extends StatelessWidget {
  const _ApprovalsCard({required this.data, required this.onOpen});

  final HomeWork data;
  final void Function(String label, String? route) onOpen;

  @override
  Widget build(BuildContext context) {
    final items = data.approvals.items;
    return _Card(
      key: const ValueKey('home-approvals'),
      title: 'Persetujuan Saya',
      child: items.isEmpty
          ? const Text(
              'Tidak ada persetujuan menunggu.',
              style: TextStyle(fontSize: 13, color: AimsColors.muted),
            )
          : Column(
              children: [
                for (final item in items)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${item.code} · ${item.title}'),
                    subtitle: item.requesterName == null
                        ? null
                        : Text(
                            'Pemohon: ${item.requesterName}',
                            style: const TextStyle(fontSize: 12),
                          ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => onOpen(
                      '${item.code} ${item.title}',
                      item.route,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.data});

  final HomeWork data;

  @override
  Widget build(BuildContext context) {
    final progress = data.audit.progress;
    return _Card(
      key: const ValueKey('home-target'),
      title: 'Target vs Aktual',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (progress.target > 0) ...[
            Text(
              '${progress.actual} dari ${progress.target} audit selesai (${progress.percent}%)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (progress.actual / progress.target).clamp(0.0, 1.0),
                minHeight: 6,
              ),
            ),
          ],
          if (data.targets.isNotEmpty)
            for (final target in data.targets.take(5))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${target.kpiCode} · ${target.kpiName}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      '${_fmt(target.actual)} / ${_fmt(target.target)}',
                      style: const TextStyle(
                        fontFamily: 'IBM Plex Mono',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
          if (progress.target == 0 && data.targets.isEmpty)
            const Text(
              'Belum ada data target.',
              style: TextStyle(fontSize: 13, color: AimsColors.muted),
            ),
        ],
      ),
    );
  }
}

class _CasesCard extends StatelessWidget {
  const _CasesCard({required this.data, required this.onOpen});

  final HomeWork data;
  final void Function(String label, String? route) onOpen;

  @override
  Widget build(BuildContext context) {
    final tasks = data.tasks;
    return _Card(
      key: const ValueKey('home-cases'),
      title: 'Kasus Saya',
      child: tasks.isEmpty
          ? const Text(
              'Belum ada kasus terbuka.',
              style: TextStyle(fontSize: 13, color: AimsColors.muted),
            )
          : Column(
              children: [
                for (final task in tasks.take(10))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${task.code} · ${task.title}'),
                    subtitle: Text(
                      [
                        task.nextAction.isEmpty ? task.status : task.nextAction,
                        if (task.dueDate != null)
                          'Jatuh tempo ${formatDate(task.dueDate!)}',
                        if (task.overdue) 'Terlambat',
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 12,
                        color: task.overdue
                            ? AimsColors.nonComply
                            : AimsColors.muted,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => onOpen(
                      '${task.code} ${task.title}',
                      task.route,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _RecentPinnedCard extends StatelessWidget {
  const _RecentPinnedCard({
    required this.state,
    required this.onOpen,
    required this.onTogglePin,
  });

  final HomePersonalState state;
  final ValueChanged<HomeLink> onOpen;
  final ValueChanged<HomeLink> onTogglePin;

  @override
  Widget build(BuildContext context) {
    final pinnedRoutes = {for (final link in state.pinned) link.route};
    return _Card(
      key: const ValueKey('home-recent'),
      title: 'Terbaru & Disematkan',
      child: state.recent.isEmpty && state.pinned.isEmpty
          ? const Text(
              'Belum ada aktivitas terbaru.',
              style: TextStyle(fontSize: 13, color: AimsColors.muted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final link in state.pinned)
                  _LinkRow(
                    link: link,
                    pinned: true,
                    onOpen: () => onOpen(link),
                    onTogglePin: () => onTogglePin(link),
                  ),
                for (final link in state.recent)
                  _LinkRow(
                    link: link,
                    pinned: pinnedRoutes.contains(link.route),
                    onOpen: () => onOpen(link),
                    onTogglePin: () => onTogglePin(link),
                  ),
              ],
            ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.link,
    required this.pinned,
    required this.onOpen,
    required this.onTogglePin,
  });

  final HomeLink link;
  final bool pinned;
  final VoidCallback onOpen;
  final VoidCallback onTogglePin;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(link.label, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: IconButton(
        tooltip: pinned ? 'Lepas sematan' : 'Sematkan',
        icon: Icon(
          pinned ? Icons.push_pin : Icons.push_pin_outlined,
          size: 18,
        ),
        onPressed: onTogglePin,
      ),
      onTap: onOpen,
    );
  }
}

class _QuickCaptureCard extends ConsumerStatefulWidget {
  const _QuickCaptureCard();

  @override
  ConsumerState<_QuickCaptureCard> createState() => _QuickCaptureCardState();
}

class _QuickCaptureCardState extends ConsumerState<_QuickCaptureCard> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }
    _controller.clear();
    await ref.read(homePersonalProvider.notifier).addNote(text);
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(homePersonalProvider).value?.notes ?? const [];
    return _Card(
      key: const ValueKey('home-quick-capture'),
      title: 'Quick Capture',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Catatan tindak lanjut pribadi. Tidak mengubah status AIMS.',
            style: TextStyle(fontSize: 12, color: AimsColors.muted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('home-quick-capture-input'),
                  controller: _controller,
                  decoration: const InputDecoration(
                    hintText: 'Tambah catatan pribadi',
                  ),
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 112,
                child: FilledButton(
                  key: const Key('home-quick-capture-add'),
                  onPressed: _add,
                  child: const Text('Tambah'),
                ),
              ),
            ],
          ),
          for (var index = 0; index < notes.length; index++)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(notes[index]),
              trailing: IconButton(
                tooltip: 'Hapus catatan',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => ref
                    .read(homePersonalProvider.notifier)
                    .removeNote(index),
              ),
            ),
        ],
      ),
    );
  }
}

class _HelpCard extends ConsumerWidget {
  const _HelpCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = switch (ref.watch(sessionControllerProvider)) {
      SessionAuthenticated(:final profile) => profile,
      _ => null,
    };
    return _Card(
      key: const ValueKey('home-help'),
      title: 'Bantuan & Manual',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Panduan kontekstual dan referensi SOP/IK/IVS untuk tugas aktif.',
            style: TextStyle(fontSize: 13, color: AimsColors.muted),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: AimsColors.surface,
              builder: (_) => _HelpSheet(profile: profile),
            ),
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: const Text('Buka Bantuan'),
          ),
        ],
      ),
    );
  }
}

class _HelpSheet extends StatelessWidget {
  const _HelpSheet({required this.profile});

  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final modules = profile == null
        ? const <MobileModule>[]
        : mobileModulesFor(profile!);
    final entries = modules.isEmpty
        ? const [
            (
              'AIMS User Manual',
              'Navigasi, Beranda, aksi, bukti, laporan, dan pencarian.',
              'SOP/IK/IVS sesuai modul aktif dapat dibuka di web AIMS.',
            ),
          ]
        : [
            for (final module in modules) _manualFor(module),
          ];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bantuan & Manual',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (final entry in entries) ...[
              Text(
                entry.$1,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(entry.$2),
              const SizedBox(height: 4),
              Text(
                entry.$3,
                style: const TextStyle(fontSize: 12, color: AimsColors.muted),
              ),
              const SizedBox(height: 12),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tutup'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

(String, String, String) _manualFor(MobileModule module) => switch (module) {
  MobileModule.audit => (
    'Internal Audit User Manual',
    'Rencana → jadwal → mulai → checklist & bukti → submit → tutup audit.',
    'Referensi: Audit Planning & Scheduling Manual, Checklist & Evidence Guide, SOP/IK/IVS proses yang diaudit.',
  ),
  MobileModule.fiveS => (
    '5S Manual',
    'Jadwal → patroli → penilaian lima domain → hitung skor → selesai → evaluasi gap.',
    'Referensi: 5S Coordinator Manual, SOP/IK/IVS area kerja, standar visual 5S.',
  ),
  MobileModule.p3 => (
    'P3 Pemimpin Manual',
    'Jadwal → mulai → isi kriteria → submit → verifikasi → selesai.',
    'Referensi: Leader Standard Work, P3 Pemimpin Manual, SOP/IK proses.',
  ),
  MobileModule.capa => (
    'NCR & CAPA Manual',
    'Temuan → CAPA → analisis akar masalah → rencana → implementasi → verifikasi → efektivitas → tutup.',
    'Referensi: Root Cause Analysis Guide, NCR & CAPA Manual, SOP/IK/IVS terkait temuan.',
  ),
};

String? _routeForException(HomeExceptionItem item) => item.route;

String _fmt(double? value) =>
    value == null ? '-' : value.toStringAsFixed(2);
