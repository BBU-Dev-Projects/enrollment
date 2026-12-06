import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

/// Connects a list's internal page state to a pagination footer outside the
/// scroll view.
class PaginationController extends ChangeNotifier {
  int _page = 1;
  int _lastPage = 1;
  ValueChanged<int>? _onPageChanged;

  int get page => _page;
  int get lastPage => _lastPage;

  void attach({
    required int page,
    required int lastPage,
    required ValueChanged<int> onPageChanged,
  }) {
    _onPageChanged = onPageChanged;
    update(page: page, lastPage: lastPage);
  }

  void update({required int page, required int lastPage}) {
    if (_page == page && _lastPage == lastPage) return;
    _page = page;
    _lastPage = lastPage;
    notifyListeners();
  }

  void request(int page) => _onPageChanged?.call(page);

  void detach() => _onPageChanged = null;
}

/// Footer that follows a [PaginationController] outside the list.
class PaginationFooter extends StatelessWidget {
  final PaginationController controller;

  const PaginationFooter({super.key, required this.controller});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => PaginationControls(
      page: controller.page,
      lastPage: controller.lastPage,
      scrollToTop: false,
      onPageChanged: controller.request,
    ),
  );
}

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

  /// First, last, and neighbouring pages, with `null` for a gap.
  List<int?> _visiblePages() {
    if (lastPage <= 7) return [for (var i = 1; i <= lastPage; i++) i];
    if (page <= 4) return [1, 2, 3, 4, 5, null, lastPage];
    if (page >= lastPage - 3) {
      return [1, null, for (var i = lastPage - 4; i <= lastPage; i++) i];
    }
    return [1, null, page - 1, page, page + 1, null, lastPage];
  }

  @override
  Widget build(BuildContext context) {
    if (lastPage <= 1) return const SizedBox.shrink();
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size(36, 36),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      visualDensity: VisualDensity.compact,
      foregroundColor: AppColors.ink,
      side: BorderSide(color: AppColors.line),
      iconSize: 18,
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Semantics(
        liveRegion: true,
        label: context.tr('Page {0} of {1}', [page, lastPage]),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              style: style,
              onPressed: isLoading || page <= 1
                  ? null
                  : () => _changePage(context, page - 1),
              icon: const Icon(Icons.chevron_left_rounded),
              label: Text(context.tr('Previous')),
            ),
            for (final target in _visiblePages())
              if (target == null)
                SizedBox(
                  width: 20,
                  child: Center(
                    child: Text('…', style: TextStyle(color: AppColors.muted)),
                  ),
                )
              else if (target == page)
                Semantics(
                  selected: true,
                  label: context.tr('Page {0}', [target]),
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.ink,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$target',
                      style: TextStyle(
                        color: AppColors.onInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              else
                OutlinedButton(
                  style: style,
                  onPressed: isLoading
                      ? null
                      : () => _changePage(context, target),
                  child: Text('$target'),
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
      ),
    );
  }
}
