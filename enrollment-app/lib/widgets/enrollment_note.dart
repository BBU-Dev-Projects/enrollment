import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

/// Keeps review notes compact while preserving access to the complete text.
class EnrollmentNote extends StatelessWidget {
  final String note;

  const EnrollmentNote({super.key, required this.note});

  void _readMore(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.tr('Note')),
        content: SelectableText(note.trim()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('Close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = context.tr('Note: {0}', [note.trim()]);
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            maxLines: 2,
            ellipsis: '…',
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            locale: Localizations.localeOf(context),
          )..layout(maxWidth: constraints.maxWidth);
          final truncated = painter.didExceedMaxLines;
          painter.dispose();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
              if (truncated)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _readMore(context),
                    child: Text(context.tr('Read more')),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
