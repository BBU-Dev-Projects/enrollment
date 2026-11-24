import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

class AnnouncementImage extends StatelessWidget {
  final String? url;
  final Uint8List? bytes;
  final double width;
  final double height;
  final BoxFit fit;

  const AnnouncementImage({
    super.key,
    this.url,
    this.bytes,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: AppColors.surface,
      child: const Center(
        child: Icon(Icons.campaign_outlined, color: AppColors.muted),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: width,
        height: height,
        child: bytes != null
            ? Image.memory(
                bytes!,
                fit: fit,
                errorBuilder: (_, _, _) => placeholder,
              )
            : url == null
            ? placeholder
            : Image.network(
                url!,
                fit: fit,
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
