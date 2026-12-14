import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/lookup_option.dart';
import '../../data/repositories/lookup_repository.dart';
import 'mobile_page_header.dart';
import 'scrollable_page.dart';

Future<LookupOption?> showLookupSheet(
  BuildContext context, {
  required String path,
  required String title,
  String? query,
  bool showSearch = true,
}) {
  final repository = ProviderScope.containerOf(context, listen: false)
      .read(lookupRepositoryProvider);
  return showModalBottomSheet<LookupOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AimsColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
    ),
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.7,
      child: _LookupSheet(
        repository: repository,
        path: path,
        title: title,
        initialQuery: query,
        showSearch: showSearch,
      ),
    ),
  );
}

class _LookupSheet extends StatefulWidget {
  const _LookupSheet({
    required this.repository,
    required this.path,
    required this.title,
    this.initialQuery,
    required this.showSearch,
  });

  final LookupRepository repository;
  final String path;
  final String title;
  final String? initialQuery;
  final bool showSearch;

  @override
  State<_LookupSheet> createState() => _LookupSheetState();
}

class _LookupSheetState extends State<_LookupSheet> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<LookupOption>? _options;
  AppFailure? _error;
  bool _loading = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery ?? '';
    _load(_searchController.text);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _load(value));
  }

  Future<void> _load(String query) async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final options = await widget.repository.options(
        widget.path,
        query: query.trim().isEmpty ? null : query,
      );
      if (!mounted || request != _request) {
        return;
      }
      setState(() {
        _options = options;
        _loading = false;
      });
    } on AppFailure catch (failure) {
      if (!mounted || request != _request) {
        return;
      }
      setState(() {
        _error = failure;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _request) {
        return;
      }
      setState(() {
        _error = const AppFailure(message: 'Tidak dapat memuat data.');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MobilePageHeader(
          eyebrow: 'PILIH',
          title: widget.title,
          action: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, size: 20),
            tooltip: 'Tutup',
          ),
        ),
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        if (widget.showSearch)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: _onQueryChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari…',
                isDense: true,
                filled: true,
                fillColor: AimsColors.paper,
                prefixIcon: const Icon(Icons.search, size: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AimsColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AimsColors.border),
                ),
              ),
            ),
          ),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _body() {
    final options = _options;
    if (options == null) {
      if (_error != null) {
        return _Message(
          icon: Icons.cloud_off_outlined,
          title: _error!.message,
          action: TextButton(
            onPressed: () => _load(_searchController.text),
            child: const Text('Coba lagi'),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }
    if (options.isEmpty) {
      return _Message(
        icon: Icons.search_off,
        title: _loading ? 'Mencari…' : 'Tidak ada hasil.',
      );
    }
    return ScrollablePage(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        children: [
          for (var index = 0; index < options.length; index++) ...[
            if (index > 0)
              const Divider(height: 1, color: AimsColors.border),
            _OptionRow(option: options[index]),
          ],
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.option});

  final LookupOption option;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).pop(option);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(option.label, style: textTheme.bodyLarge),
                  if (option.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(option.subtitle!, style: textTheme.bodySmall),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AimsColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, this.action});

  final IconData icon;
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: AimsColors.muted),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (action != null) ...[const SizedBox(height: 8), action!],
          ],
        ),
      ),
    );
  }
}
