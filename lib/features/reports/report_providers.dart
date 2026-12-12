import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../data/models/report_center.dart';
import '../home/module_access.dart';

final reportCatalogProvider = FutureProvider<List<ReportCatalogItem>>(
  (ref) => ref.watch(reportCenterRepositoryProvider).catalog(),
);

List<ReportCatalogItem> reportsForModules(
  List<MobileModule> modules,
  List<ReportCatalogItem> catalog,
) {
  final categories = modules.map((module) => module.reportCategory).toSet();
  return catalog
      .where(
        (item) => item.category != null && categories.contains(item.category),
      )
      .toList(growable: false);
}
