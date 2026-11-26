import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_localizations.dart';

/// Loads receipts through the authenticated API, including on the web.
class ReceiptImage extends StatefulWidget {
  final int paymentId;

  const ReceiptImage({super.key, required this.paymentId});

  @override
  State<ReceiptImage> createState() => _ReceiptImageState();
}

class _ReceiptImageState extends State<ReceiptImage> {
  late Future<Uint8List> _image;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ReceiptImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paymentId != widget.paymentId) _load();
  }

  void _load() => _image = ApiClient.instance.getReceipt(widget.paymentId);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _image,
    builder: (context, snapshot) {
      if (snapshot.hasError) return _error;
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return Image.memory(
        snapshot.data!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _error,
      );
    },
  );

  Widget get _error => Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Text(context.tr('Could not load the receipt image.')),
    ),
  );
}
