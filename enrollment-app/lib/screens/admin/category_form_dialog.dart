import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_localizations.dart';
import '../../models/course_category.dart';
import '../../services/category_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/error_banner.dart';

Future<CourseCategory?> showCategoryFormDialog(
  BuildContext context, {
  CourseCategory? category,
}) async {
  final tr = context.translations.tr;
  final saved = await showDialog<CourseCategory>(
    context: context,
    builder: (_) => _CategoryFormDialog(category: category),
  );
  if (saved != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      AppToast(
        category == null ? tr('Category created.') : tr('Category updated.'),
      ),
    );
  }
  return saved;
}

class _CategoryFormDialog extends StatefulWidget {
  final CourseCategory? category;
  const _CategoryFormDialog({this.category});

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final tr = context.translations.tr;
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final category = await CategoryService().save(
        _name.text.trim(),
        id: widget.category?.id,
      );
      if (!mounted) return;
      Navigator.of(context).pop(category);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : tr('Could not save category. Please try again.');
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: Text(
        widget.category == null
            ? context.tr('New category')
            : context.tr('Edit category'),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              ErrorBanner(_error!),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _name,
              autofocus: true,
              enabled: !_saving,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: context.tr('Category name'),
                hintText: context.tr('e.g. Mathematics'),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? context.tr('Enter a category name')
                  : null,
            ),
            const SizedBox(height: 24),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: 12,
              overflowSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: Text(context.tr('Cancel')),
                ),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.category == null
                              ? context.tr('Create')
                              : context.tr('Save'),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
