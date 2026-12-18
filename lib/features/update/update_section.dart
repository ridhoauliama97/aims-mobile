import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'update_controller.dart';

class UpdateSection extends ConsumerStatefulWidget {
  const UpdateSection({super.key});

  @override
  ConsumerState<UpdateSection> createState() => _UpdateSectionState();
}

class _UpdateSectionState extends ConsumerState<UpdateSection> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) {
        return;
      }
      if (ref.read(updateControllerProvider).status == UpdateStatus.idle) {
        unawaited(
          ref
              .read(updateControllerProvider.notifier)
              .checkForUpdate(silent: true),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(updateControllerProvider);
    final controller = ref.read(updateControllerProvider.notifier);
    final theme = Theme.of(context).textTheme;
    final release = state.release;

    if (state.status == UpdateStatus.checking) {
      return Row(
        key: const Key('update-checking'),
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Text('Memeriksa pembaruan...', style: theme.bodySmall),
        ],
      );
    }

    if (state.status == UpdateStatus.idle ||
        state.status == UpdateStatus.upToDate) {
      return Column(
        key: const Key('update-idle'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.status == UpdateStatus.upToDate)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: AimsColors.comply,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Aplikasi sudah versi terbaru.',
                      style: theme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          TextButton.icon(
            key: const Key('update-check'),
            onPressed: () => controller.checkForUpdate(),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
            ),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(
              state.status == UpdateStatus.upToDate
                  ? 'Periksa lagi'
                  : 'Periksa pembaruan',
            ),
          ),
        ],
      );
    }

    if (release == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            state.error ?? 'Gagal memeriksa pembaruan.',
            key: const Key('update-error'),
            style: theme.bodySmall?.copyWith(color: AimsColors.nonComply),
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            key: const Key('update-check'),
            onPressed: () => controller.checkForUpdate(),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
            ),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Periksa lagi'),
          ),
        ],
      );
    }

    return Container(
      key: const Key('update-card'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AimsColors.blue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AimsColors.blue.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.system_update_alt,
                size: 18,
                color: AimsColors.blue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_title(state.status), style: theme.titleSmall),
              ),
              Text('Build ${release.buildNumber}', style: theme.labelSmall),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Versi ${release.versionName} (Build ${release.buildNumber}) tersedia.',
            style: theme.bodySmall,
          ),
          if (release.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              release.notes.trim(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.bodySmall,
            ),
          ],
          if (state.status == UpdateStatus.downloading) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                key: const Key('update-progress'),
                value: state.progress,
                minHeight: 5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              state.progress == null || state.progress! <= 0
                  ? 'Mengunduh pembaruan...'
                  : 'Mengunduh pembaruan... ${(state.progress! * 100).round()}%',
              key: const Key('update-progress-label'),
              style: theme.bodySmall,
            ),
          ],
          if (state.status == UpdateStatus.needsPermission) ...[
            const SizedBox(height: 8),
            Text(
              'Izinkan AIMS memasang aplikasi dari sumber ini terlebih dahulu.',
              style: theme.bodySmall?.copyWith(color: AimsColors.pending),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('update-open-settings'),
              onPressed: controller.openInstallSettings,
              child: const Text('Buka Pengaturan'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('update-retry'),
              onPressed: controller.updateNow,
              child: const Text('Coba lagi'),
            ),
          ],
          if (state.status == UpdateStatus.available) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              key: const Key('update-now'),
              onPressed: controller.updateNow,
              icon: const Icon(Icons.download_outlined, size: 18),
              label: const Text('Perbarui sekarang'),
            ),
          ],
          if (state.status == UpdateStatus.readyToInstall) ...[
            const SizedBox(height: 8),
            Text(
              'Pembaruan siap dipasang. Ikuti langkah di penginstal Android.',
              style: theme.bodySmall,
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              key: const Key('update-install'),
              onPressed: controller.updateNow,
              icon: const Icon(Icons.install_mobile_outlined, size: 18),
              label: const Text('Pasang sekarang'),
            ),
          ],
          if (state.status == UpdateStatus.error) ...[
            const SizedBox(height: 8),
            Text(
              state.error ?? 'Gagal memperbarui aplikasi.',
              key: const Key('update-error'),
              style: theme.bodySmall?.copyWith(color: AimsColors.nonComply),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('update-retry'),
              onPressed: controller.updateNow,
              child: const Text('Coba lagi'),
            ),
          ],
        ],
      ),
    );
  }

  String _title(UpdateStatus status) {
    return switch (status) {
      UpdateStatus.needsPermission => 'Izin pemasangan diperlukan',
      UpdateStatus.downloading => 'Mengunduh pembaruan',
      UpdateStatus.readyToInstall => 'Pembaruan siap dipasang',
      UpdateStatus.error => 'Pembaruan gagal',
      _ => 'Pembaruan tersedia',
    };
  }
}
