import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class ScrollablePage extends StatefulWidget {
  const ScrollablePage({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.stickyFooter,
    this.controller,
  });

  final Widget child;
  final EdgeInsets padding;
  final Widget? stickyFooter;
  final ScrollController? controller;

  @override
  State<ScrollablePage> createState() => _ScrollablePageState();
}

class _ScrollablePageState extends State<ScrollablePage> {
  late final ScrollController _controller =
      widget.controller ?? ScrollController();
  late final bool _ownsController = widget.controller == null;
  final _scrollKey = GlobalKey();
  bool _overflowing = false;
  bool _atTop = true;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) {
      return;
    }
    final atTop = _controller.position.pixels <= 0;
    if (atTop != _atTop) {
      setState(() => _atTop = atTop);
    }
  }

  void _updateMetrics(ScrollMetrics metrics) {
    final overflowing = metrics.maxScrollExtent > 0;
    if (overflowing != _overflowing && mounted) {
      setState(() => _overflowing = overflowing);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scrollView = SingleChildScrollView(
      key: _scrollKey,
      controller: _controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: widget.padding,
      child: widget.child,
    );

    // The keyed scroll view survives the Scrollbar wrapper toggling while the
    // keyboard shrinks the viewport, so focused fields keep their state.
    final body = NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _updateMetrics(notification.metrics);
        });
        return false;
      },
      child: _overflowing
          ? Scrollbar(
              controller: _controller,
              thumbVisibility: true,
              thickness: 2,
              radius: const Radius.circular(1),
              interactive: true,
              child: scrollView,
            )
          : scrollView,
    );

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(child: body),
              if (_overflowing)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(child: _fade(top: true)),
                ),
              if (_overflowing)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(child: _fade(top: false)),
                ),
              if (_overflowing)
                Positioned(
                  bottom: 8,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 150),
                        child: _atTop
                            ? _ScrollCue(key: const ValueKey('scroll-cue'))
                            : const SizedBox.shrink(key: ValueKey('no-cue')),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.stickyFooter != null) widget.stickyFooter!,
      ],
    );
  }

  Widget _fade({required bool top}) {
    final transparent = AimsColors.paper.withValues(alpha: 0);
    return Container(
      height: 12,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: top ? Alignment.topCenter : Alignment.bottomCenter,
          end: top ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [AimsColors.paper, transparent],
        ),
      ),
    );
  }
}

class _ScrollCue extends StatelessWidget {
  const _ScrollCue({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AimsColors.paper.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AimsColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Gulir', style: Theme.of(context).textTheme.labelSmall),
          const Icon(
            Icons.keyboard_arrow_down,
            size: 14,
            color: AimsColors.muted,
          ),
        ],
      ),
    );
  }
}
