import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/storage/local_store.dart';
import '../session/session_controller.dart';

class HomeLink {
  const HomeLink({required this.label, required this.route});

  factory HomeLink.fromJson(Map<String, dynamic> json) => HomeLink(
    label: json['label'] as String? ?? '',
    route: json['route'] as String? ?? '',
  );

  final String label;
  final String route;

  Map<String, dynamic> toJson() => {'label': label, 'route': route};
}

class HomePersonalState {
  const HomePersonalState({
    this.recent = const [],
    this.pinned = const [],
    this.notes = const [],
  });

  final List<HomeLink> recent;
  final List<HomeLink> pinned;
  final List<String> notes;

  HomePersonalState copyWith({
    List<HomeLink>? recent,
    List<HomeLink>? pinned,
    List<String>? notes,
  }) => HomePersonalState(
    recent: recent ?? this.recent,
    pinned: pinned ?? this.pinned,
    notes: notes ?? this.notes,
  );
}

class HomePersonalController extends AsyncNotifier<HomePersonalState> {
  LocalStore? _store;

  @override
  Future<HomePersonalState> build() async {
    ref.watch(currentUserIdProvider);
    LocalStore? store;
    try {
      final userId = ref.read(currentUserIdProvider);
      if (userId != null) {
        store = ref.read(userStorageProvider).forUser(userId);
      }
    } catch (_) {
      store = null;
    }
    _store = store;
    if (store == null) {
      return const HomePersonalState();
    }
    try {
      final json = await store.readJson('home/personal.json');
      if (json == null) {
        return const HomePersonalState();
      }
      return HomePersonalState(
        recent: _links(json['recent']),
        pinned: _links(json['pinned']),
        notes: [
          for (final note in json['notes'] as List? ?? const [])
            if (note is String && note.trim().isNotEmpty) note,
        ],
      );
    } catch (_) {
      return const HomePersonalState();
    }
  }

  Future<void> recordRecent(String label, String route) async {
    if (label.trim().isEmpty || route.trim().isEmpty) {
      return;
    }
    final current = state.value ?? const HomePersonalState();
    final next = [
      HomeLink(label: label.trim(), route: route),
      ...current.recent.where((link) => link.route != route),
    ].take(5).toList(growable: false);
    state = AsyncData(current.copyWith(recent: next));
    await _persist();
  }

  Future<void> togglePin(String label, String route) async {
    final current = state.value ?? const HomePersonalState();
    final exists = current.pinned.any((link) => link.route == route);
    final next = exists
        ? current.pinned.where((link) => link.route != route).toList(growable: false)
        : [
            HomeLink(label: label.trim(), route: route),
            ...current.pinned,
          ];
    state = AsyncData(current.copyWith(pinned: next));
    await _persist();
  }

  Future<void> addNote(String text) async {
    final value = text.trim();
    if (value.isEmpty) {
      return;
    }
    final current = state.value ?? const HomePersonalState();
    state = AsyncData(
      current.copyWith(notes: [value, ...current.notes]),
    );
    await _persist();
  }

  Future<void> removeNote(int index) async {
    final current = state.value ?? const HomePersonalState();
    if (index < 0 || index >= current.notes.length) {
      return;
    }
    final notes = [...current.notes]..removeAt(index);
    state = AsyncData(current.copyWith(notes: notes));
    await _persist();
  }

  Future<void> _persist() async {
    final store = _store;
    final value = state.value;
    if (store == null || value == null) {
      return;
    }
    try {
      await store.writeJson('home/personal.json', {
        'recent': [for (final link in value.recent) link.toJson()],
        'pinned': [for (final link in value.pinned) link.toJson()],
        'notes': value.notes,
      });
    } catch (_) {}
  }
}

final homePersonalProvider =
    AsyncNotifierProvider<HomePersonalController, HomePersonalState>(
      HomePersonalController.new,
    );

List<HomeLink> _links(Object? value) => [
  for (final item in value as List? ?? const [])
    if (item is Map)
      HomeLink.fromJson(Map<String, dynamic>.from(item)),
];
