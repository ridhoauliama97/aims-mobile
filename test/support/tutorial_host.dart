import 'package:material_ui/material_ui.dart';
import 'package:showcaseview/showcaseview.dart';

class TutorialHost extends StatefulWidget {
  const TutorialHost({super.key, required this.child});

  final Widget child;

  @override
  State<TutorialHost> createState() => _TutorialHostState();
}

class _TutorialHostState extends State<TutorialHost> {
  late final ShowcaseView _showcase;

  @override
  void initState() {
    super.initState();
    _showcase = ShowcaseView.register();
  }

  @override
  void dispose() {
    _showcase.unregister();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
