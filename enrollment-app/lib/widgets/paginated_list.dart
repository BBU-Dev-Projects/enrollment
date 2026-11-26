import 'package:flutter/material.dart';

import '../core/constants.dart';
import 'pagination_controls.dart';

/// Pages a complete collection inside the screen's existing scroll view.
/// Filtering happens before slicing, so search includes every record.
class PaginatedList<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext context, T item)? itemBuilder;
  final Widget Function(BuildContext context, List<T> items)? pageBuilder;
  final Object? resetKey;
  final int pageSize;

  const PaginatedList({
    super.key,
    required this.items,
    this.itemBuilder,
    this.pageBuilder,
    this.resetKey,
    this.pageSize = AppConstants.pageSize,
  }) : assert(pageSize > 0),
       assert((itemBuilder == null) != (pageBuilder == null));

  @override
  State<PaginatedList<T>> createState() => _PaginatedListState<T>();
}

class _PaginatedListState<T> extends State<PaginatedList<T>> {
  final _startKey = GlobalKey();
  int _page = 1;

  /// Brings the first record of the new page into view, without jumping past
  /// whatever the screen shows above the list.
  void _changePage(int page) {
    setState(() => _page = page);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final start = _startKey.currentContext;
      if (start == null || !start.mounted) return;
      Scrollable.ensureVisible(
        start,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  int get _lastPage => widget.items.isEmpty
      ? 1
      : (widget.items.length + widget.pageSize - 1) ~/ widget.pageSize;

  @override
  void didUpdateWidget(covariant PaginatedList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.resetKey != oldWidget.resetKey ||
        widget.pageSize != oldWidget.pageSize) {
      _page = 1;
    }
    _page = _page.clamp(1, _lastPage);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final items = widget.items
        .skip((_page - 1) * widget.pageSize)
        .take(widget.pageSize)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(key: _startKey),
        if (widget.pageBuilder != null)
          widget.pageBuilder!(context, items)
        else
          for (final item in items) widget.itemBuilder!(context, item),
        PaginationControls(
          page: _page,
          lastPage: _lastPage,
          scrollToTop: false,
          onPageChanged: _changePage,
        ),
      ],
    );
  }
}
