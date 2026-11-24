import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../models/course_category.dart';
import '../../services/category_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';

class CategoryFormScreen extends StatefulWidget {
  final CourseCategory? category;
  const CategoryFormScreen({super.key, this.category});

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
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
    if (!_formKey.currentState!.validate()) return;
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
      ScaffoldMessenger.of(context).showSnackBar(
        AppToast(
          widget.category == null ? 'Category created.' : 'Category updated.',
        ),
      );
      Navigator.of(context).pop(category);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : 'Could not save category. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => GradientScaffold(
    appBar: AppBar(
      title: Text(widget.category == null ? 'New category' : 'Edit category'),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                ErrorBanner(_error!),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _name,
                enabled: !_saving,
                maxLength: 100,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) {
                  if (!_saving) _save();
                },
                decoration: const InputDecoration(
                  labelText: 'Category name',
                  hintText: 'e.g. Mathematics',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a category name'
                    : null,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.category == null ? 'Create' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
