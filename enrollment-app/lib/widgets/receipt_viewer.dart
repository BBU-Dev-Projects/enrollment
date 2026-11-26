import 'package:flutter/material.dart';

import 'receipt_image.dart';

/// Opens a receipt image full-size. Pinch or scroll to zoom.
void showReceiptViewer(BuildContext context, int paymentId) {
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      constraints: const BoxConstraints(minWidth: 800, maxWidth: 800),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          InteractiveViewer(child: ReceiptImage(paymentId: paymentId)),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton.filledTonal(
              onPressed: () => Navigator.of(ctx).pop(),
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    ),
  );
}
