import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

/// Asks for a short text. Returns the text (empty if optional and left blank),
/// or null if the user cancelled.
Future<String?> showNoteDialog(
  BuildContext context, {
  required String title,
  required String label,
  required String confirmLabel,
  bool required = false,
  bool destructive = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _NoteDialog(
      title: title,
      label: label,
      confirmLabel: confirmLabel,
      required: required,
      destructive: destructive,
    ),
  );
}

class _NoteDialog extends StatefulWidget {
  final String title;
  final String label;
  final String confirmLabel;
  final bool required;
  final bool destructive;

  const _NoteDialog({
    required this.title,
    required this.label,
    required this.confirmLabel,
    required this.required,
    required this.destructive,
  });

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _ctrl.text.trim();
    if (widget.required && text.isEmpty) {
      setState(() => _error = context.tr('Enter a reason'));
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _ctrl,
            autofocus: true,
            maxLines: 3,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: context.tr(widget.label),
              hintText: widget.required
                  ? context.tr('Enter a reason')
                  : context.tr('Add a note'),
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            spacing: 12,
            overflowSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.tr('Cancel')),
              ),
              FilledButton(
                onPressed: _confirm,
                style: widget.destructive
                    ? FilledButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                      )
                    : null,
                child: Text(widget.confirmLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
