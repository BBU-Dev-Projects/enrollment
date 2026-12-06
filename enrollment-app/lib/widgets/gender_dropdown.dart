import 'package:flutter/material.dart';

import '../core/app_localizations.dart';
import 'app_dropdown_field.dart';

/// Optional gender select used on account and teacher forms.
class GenderDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?>? onChanged;

  const GenderDropdown({super.key, this.value, this.onChanged});

  static const male = 'male';
  static const female = 'female';
  static const none = 'none';

  @override
  Widget build(BuildContext context) => AppDropdownField<String>(
    key: ValueKey(value),
    initialValue: value ?? none,
    decoration: InputDecoration(
      labelText: context.tr('Gender'),
      prefixIcon: const Icon(Icons.person_outline_rounded),
    ),
    items: [
      DropdownMenuItem(value: male, child: Text(context.tr('Male'))),
      DropdownMenuItem(value: female, child: Text(context.tr('Female'))),
      DropdownMenuItem(value: none, child: Text(context.tr('Not specified'))),
    ],
    onChanged: onChanged == null
        ? null
        : (selected) => onChanged!(selected == none ? null : selected),
  );
}
