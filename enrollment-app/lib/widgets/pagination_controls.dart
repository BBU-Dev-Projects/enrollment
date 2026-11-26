import 'package:flutter/material.dart';

import '../core/app_localizations.dart';

/// Shared navigation for local collections and API-backed pages.
class PaginationControls extends StatelessWidget {
  final int page;
  final int lastPage;
  final bool isLoading;
  final ValueChanged<int> onPageChanged;

  /// Jump to the top of the page after changing pages. Lists embedded lower
  /// on a page turn this off and scroll to their own start instead.
  final bool scrollToTop;

  const PaginationControls({
    super.key,
    required this.page,
    required this.lastPage,
    required this.onPageChanged,
    this.isLoading = false,
    this.scrollToTop = true,
  });

  void _changePage(BuildContext context, int target) {
    final position = Scrollable.maybeOf(context)?.position;
    onPageChanged(target);
    if (scrollToTop && position != null && position.hasContentDimensions) {
      position.animateTo(
        position.minScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 34),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      visualDensity: VisualDensity.compact,
      iconSize: 18,
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
    // Page count on the left, compact buttons on the right. Narrow screens
    // or enlarged text wrap the buttons onto their own line.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 4,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              context.tr('Page {0} of {1}', [page, lastPage]),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                style: style,
                onPressed: isLoading || page <= 1
                    ? null
                    : () => _changePage(context, page - 1),
                icon: const Icon(Icons.chevron_left_rounded),
                label: Text(context.tr('Previous')),
              ),
              OutlinedButton.icon(
                style: style,
                onPressed: isLoading || page >= lastPage
                    ? null
                    : () => _changePage(context, page + 1),
                icon: const Icon(Icons.chevron_right_rounded),
                iconAlignment: IconAlignment.end,
                label: Text(context.tr('Next')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
