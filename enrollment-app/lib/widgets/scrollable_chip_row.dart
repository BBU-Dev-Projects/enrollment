import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// A single-line chip row with a soft right-edge fade and chevron hint.
class ScrollableChipRow extends StatefulWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double spacing;
  final Color? fadeColor;

  const ScrollableChipRow({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.spacing = 8,
    this.fadeColor,
  });

  @override
  State<ScrollableChipRow> createState() => _ScrollableChipRowState();
}

class _ScrollableChipRowState extends State<ScrollableChipRow> {
  final _controller = ScrollController();
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateHint);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateHint());
  }

  @override
  void didUpdateWidget(covariant ScrollableChipRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateHint());
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_updateHint)
      ..dispose();
    super.dispose();
  }

  void _updateHint() {
    if (!mounted || !_controller.hasClients) return;
    final position = _controller.position;
    final canScrollRight =
        position.maxScrollExtent > 0.5 &&
        position.pixels < position.maxScrollExtent - 0.5;
    if (canScrollRight != _canScrollRight) {
      setState(() => _canScrollRight = canScrollRight);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fade = widget.fadeColor ?? AppColors.background;
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          padding: widget.padding,
          child: Row(
            children: [
              for (var i = 0; i < widget.children.length; i++) ...[
                widget.children[i],
                if (i < widget.children.length - 1)
                  SizedBox(width: widget.spacing),
              ],
              const SizedBox(width: 36),
            ],
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _canScrollRight ? 1 : 0,
              duration: const Duration(milliseconds: 160),
              child: Container(
                width: 54,
                alignment: Alignment.centerRight,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      fade.withValues(alpha: 0),
                      fade.withValues(alpha: 0.92),
                      fade,
                    ],
                    stops: const [0, 0.55, 1],
                  ),
                ),
                padding: const EdgeInsets.only(right: 3),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
