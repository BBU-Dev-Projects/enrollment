import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

/// Shared select field for roles, courses, and school resources.
class AppDropdownField<T> extends StatelessWidget {
  final T? initialValue;
  final InputDecoration decoration;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;

  const AppDropdownField({
    super.key,
    this.initialValue,
    required this.decoration,
    required this.items,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) => ButtonTheme.fromButtonThemeData(
    // The default dropdown route adds 40 pixels outside the field's bounds.
    data: ButtonTheme.of(context).copyWith(alignedDropdown: true),
    child: DropdownButtonFormField<T>(
      initialValue: initialValue,
      isExpanded: true,
      isDense: true,
      menuMaxHeight: 300,
      borderRadius: BorderRadius.circular(12),
      dropdownColor: Colors.white,
      elevation: 3,
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      iconEnabledColor: AppColors.muted,
      iconDisabledColor: AppColors.line,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w500,
      ),
      decoration: decoration.copyWith(
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText:
            decoration.hintText ??
            context.tr("Select {0}", [
              decoration.labelText?.toLowerCase() ?? context.tr('an option'),
            ]),
      ),
      selectedItemBuilder: (context) => [
        for (final item in items)
          Align(
            alignment: Alignment.centerLeft,
            child: DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: item.child,
            ),
          ),
      ],
      items: [
        for (final item in items)
          DropdownMenuItem<T>(
            value: item.value,
            enabled: item.enabled,
            onTap: item.onTap,
            child: Row(
              children: [
                Expanded(
                  child: DefaultTextStyle.merge(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: item.child,
                  ),
                ),
                if (item.value == initialValue) ...[
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: AppColors.ink,
                  ),
                ],
              ],
            ),
          ),
      ],
      onChanged: onChanged,
      validator: validator,
    ),
  );
}
