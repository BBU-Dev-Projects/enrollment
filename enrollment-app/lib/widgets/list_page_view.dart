import 'package:flutter/material.dart';

/// Keeps list headers visible and centers empty content in the available space.
class ListPageView extends StatelessWidget {
  final List<Widget> header;
  final List<Widget> children;
  final Widget? emptyState;
  final EdgeInsets padding;

  const ListPageView({
    super.key,
    this.header = const [],
    this.children = const [],
    this.emptyState,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 24),
  });

  @override
  Widget build(BuildContext context) => CustomScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    slivers: [
      if (header.isNotEmpty)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            padding.left,
            padding.top,
            padding.right,
            0,
          ),
          sliver: SliverList.list(children: header),
        ),
      if (emptyState != null)
        SliverLayoutBuilder(
          builder: (context, constraints) => SliverToBoxAdapter(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    (constraints.viewportMainAxisExtent -
                            constraints.precedingScrollExtent)
                        .clamp(0, double.infinity),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  padding.left,
                  header.isEmpty ? padding.top : 0,
                  padding.right,
                  padding.bottom,
                ),
                child: emptyState,
              ),
            ),
          ),
        )
      else
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            padding.left,
            header.isEmpty ? padding.top : 0,
            padding.right,
            padding.bottom,
          ),
          sliver: SliverList.list(children: children),
        ),
    ],
  );
}
