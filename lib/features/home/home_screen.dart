import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'module_access.dart';
import 'widgets/home_header.dart';

const _modules = [
  (
    module: MobileModule.audit,
    title: 'Audit Internal',
    description: 'Checklist, temuan, dan submit',
  ),
  (
    module: MobileModule.fiveS,
    title: '5S',
    description: 'Patroli dan penilaian 5S',
  ),
  (
    module: MobileModule.p3,
    title: 'P3',
    description: 'Penilaian pemimpin lapangan',
  ),
  (
    module: MobileModule.capa,
    title: 'CAPA',
    description: 'Tindak lanjut temuan',
  ),
];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(accessibleModulesProvider);
    final visible = [
      for (final entry in _modules)
        if (modules.contains(entry.module)) entry,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('AIMS')),
      body: visible.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Tidak ada modul untuk peran Anda.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: EdgeInsets.zero,
              children: [
                const HomeHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    'Pilih modul kerja lapangan',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = (constraints.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (var index = 0; index < visible.length; index++)
                            SizedBox(
                              width: cardWidth,
                              child: _ModuleCard(
                                index: index + 1,
                                title: visible[index].title,
                                description: visible[index].description,
                                onTap: () =>
                                    context.push(visible[index].module.route),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.index,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final int index;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$title. $description',
      child: Material(
        color: AimsColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AimsColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      index.toString().padLeft(2, '0'),
                      style: textTheme.labelSmall,
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: AimsColors.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
