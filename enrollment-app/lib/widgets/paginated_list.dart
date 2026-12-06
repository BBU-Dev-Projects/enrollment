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

  /// When set, pagination is rendered by the screen instead of below the list.
  final PaginationController? controller;

  const PaginatedList({
    super.key,
    required this.items,
    this.itemBuilder,
    this.pageBuilder,
    this.resetKey,
    this.pageSize = AppConstants.pageSize,
    this.controller,
  }) : assert(pageSize > 0),
       assert((itemBuilder == null) != (pageBuilder == null));

  @override
  State<PaginatedList<T>> createState() => _PaginatedListState<T>();
}

class _PaginatedListState<T> extends State<PaginatedList<T>> {
  final _startKey = GlobalKey();
  int _page = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncController();
    });
  }

  @override
  void didUpdateWidget(covariant PaginatedList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.resetKey != oldWidget.resetKey ||
        widget.pageSize != oldWidget.pageSize) {
      _page = 1;
    }
    _page = _page.clamp(1, _lastPage);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.detach();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncController();
    });
  }

  @override
  void dispose() {
    widget.controller?.detach();
    super.dispose();
  }

  void _syncController() {
    widget.controller?.attach(
      page: _page,
      lastPage: _lastPage,
      onPageChanged: _changePage,
    );
  }

  /// Brings the first record of the new page into view, without jumping past
  /// whatever the screen shows above the list.
  void _changePage(int page) {
    setState(() => _page = page);
    _syncController();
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
        if (widget.controller == null)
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
