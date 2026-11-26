import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

/// One choice in an [OptionSheetField].
class SheetOption<T> {
  final T value;
  final String title;
  final String? subtitle;
  final Widget leading;
  final bool muted;

  const SheetOption({
    required this.value,
    required this.title,
    required this.leading,
    this.subtitle,
    this.muted = false,
  });
}

/// A form field that opens a searchable bottom sheet instead of a menu.
class OptionSheetField<T> extends FormField<T> {
  OptionSheetField({
    super.key,
    super.initialValue,
    super.validator,
    required String label,
    required IconData icon,
    required List<SheetOption<T>> options,
    required ValueChanged<T>? onChanged,
    bool showSubtitleInField = true,
  }) : super(
         builder: (field) {
           final context = field.context;
           SheetOption<T>? selected;
           for (final option in options) {
             if (option.value == field.value) selected = option;
           }
           final enabled = onChanged != null;
           Future<void> open() async {
             final picked = await showOptionSheet<T>(
               context,
               title: label,
               options: options,
               selected: field.value,
             );
             if (picked == null || !field.mounted) return;
             field.didChange(picked);
             onChanged?.call(picked);
           }

           return InkWell(
             borderRadius: BorderRadius.circular(12),
             onTap: enabled ? open : null,
             child: InputDecorator(
               isEmpty: selected == null,
               decoration: InputDecoration(
                 labelText: label,
                 floatingLabelBehavior: FloatingLabelBehavior.always,
                 hintText: context.tr('Select {0}', [label.toLowerCase()]),
                 prefixIcon: Icon(icon),
                 suffixIcon: const Icon(Icons.unfold_more_rounded, size: 20),
                 enabled: enabled,
                 errorText: field.errorText,
               ),
               child: selected == null
                   ? null
                   : Text.rich(
                       TextSpan(
                         text: selected.title,
                         style: const TextStyle(fontWeight: FontWeight.w600),
                         children: [
                           if (showSubtitleInField && selected.subtitle != null)
                             TextSpan(
                               text: '  ·  ${selected.subtitle}',
                               style: const TextStyle(
                                 color: AppColors.muted,
                                 fontWeight: FontWeight.w400,
                               ),
                             ),
                         ],
                       ),
                       maxLines: 1,
                       overflow: TextOverflow.ellipsis,
                     ),
             ),
           );
         },
       );
}

Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetOption<T>> options,
  T? selected,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  backgroundColor: Colors.white,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (_) =>
      _OptionSheet<T>(title: title, options: options, selected: selected),
);

class _OptionSheet<T> extends StatefulWidget {
  final String title;
  final List<SheetOption<T>> options;
  final T? selected;

  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  @override
  State<_OptionSheet<T>> createState() => _OptionSheetState<T>();
}

class _OptionSheetState<T> extends State<_OptionSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final visible = [
      for (final option in widget.options)
        if (query.isEmpty ||
            option.title.toLowerCase().contains(query) ||
            (option.subtitle?.toLowerCase().contains(query) ?? false))
          option,
    ];
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.75),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text(
                widget.title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (widget.options.length > 5)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: context.tr('Search {0}', [
                      widget.title.toLowerCase(),
                    ]),
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
            Flexible(
              child: visible.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        context.tr('No matches found.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) =>
                          _tile(context, visible[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, SheetOption<T> option) {
    final selected = option.value == widget.selected;
    return Material(
      color: selected ? AppColors.selected : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.ink : AppColors.line,
          width: selected ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(option.value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Opacity(opacity: option.muted ? 0.5 : 1, child: option.leading),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: option.muted ? AppColors.muted : AppColors.ink,
                      ),
                    ),
                    if (option.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        option.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: selected ? AppColors.ink : AppColors.line,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
