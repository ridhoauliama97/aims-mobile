import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class TutorialKeys {
  final beranda = GlobalKey();
  final chart = GlobalKey();
  final lastTask = GlobalKey();
  final laporan = GlobalKey();
  final profil = GlobalKey();
}

final tutorialKeysProvider = Provider<TutorialKeys>((ref) => TutorialKeys());
