import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/course.dart';
import '../../models/course_category.dart';
import '../../providers/auth_provider.dart';
import '../../providers/manage_courses_provider.dart';
import '../../services/category_service.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/course_thumb.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import 'category_form_dialog.dart';
import 'course_content_screen.dart';

class CourseFormScreen extends StatefulWidget {
  /// null = create a new course, otherwise edit this one.
  final Course? course;

  const CourseFormScreen({super.key, this.course});

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  static const _levelOptions = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'All Levels',
  ];

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _feeCtrl;
  late final TextEditingController _durationCtrl;

  String? _category;
  List<CourseCategory> _categories = [];
  bool _loadingCategories = true;
  String? _categoryError;
  late String _level;
  XFile? _picked;
  Uint8List? _bytes;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.course != null;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    _titleCtrl = TextEditingController(text: c?.title ?? '');
    _descCtrl = TextEditingController(text: c?.description ?? '');
    _feeCtrl = TextEditingController(
      text: c == null
          ? ''
          : (c.fee % 1 == 0
                ? c.fee.toStringAsFixed(0)
                : c.fee.toStringAsFixed(2)),
    );
    _durationCtrl = TextEditingController(
      text: c == null ? '' : c.durationMonths.toString(),
    );
    _category = c?.category;
    _level = c?.level.isNotEmpty == true ? c!.level : 'Beginner';
    _loadCategories();
  }

  Future<void> _loadCategories({String? selected}) async {
    setState(() {
      _loadingCategories = true;
      _categoryError = null;
    });
    try {
      final categories = await CategoryService().fetch();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        final value = selected ?? _category;
        _category = categories.any((item) => item.slug == value) ? value : null;
        _loadingCategories = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingCategories = false;
        _categoryError = error is ApiException
            ? error.message
            : context.tr('Could not load categories.');
      });
    }
  }

  Future<void> _newCategory() async {
    final category = await showCategoryFormDialog(context);
    if (category != null && mounted) {
      await _loadCategories(selected: category.slug);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _feeCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final tr = context.translations.tr;
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;

      if (bytes.length > 5 * 1024 * 1024) {
        setState(() => _error = tr('That photo is too large (max 5 MB).'));
        return;
      }

      setState(() {
        _picked = file;
        _bytes = bytes;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = tr('Could not open the photo picker.'));
      }
    }
  }

  Future<void> _next() async {
    final tr = context.translations.tr;
    if (_saving) return;
    if (_loadingCategories || _categoryError != null || _categories.isEmpty) {
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _saving = true;
      _error = null;
    });

    final result = await context.read<ManageCoursesProvider>().save(
      id: widget.course?.id,
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      category: _category!,
      level: _level,
      fee: _feeCtrl.text.trim(),
      durationMonths: _durationCtrl.text.trim(),
      isActive: widget.course?.isActive ?? false,
      image: _picked,
    );

    if (!mounted) return;

    if (result.error == null && result.course != null) {
      navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              CourseContentScreen(course: result.course!, courseSetup: true),
        ),
      );
      messenger.showSnackBar(
        AppToast(_isEdit ? tr('Course updated.') : tr('Course created.')),
      );
    } else {
      setState(() {
        _saving = false;
        _error = result.error;
      });
    }
  }

  Widget _emptyCategories({required bool canAdd}) {
    if (!canAdd) {
      return Text(
        context.tr('Ask an administrator to add a category.'),
        style: const TextStyle(color: AppColors.muted, height: 1.6),
      );
    }
    return Tooltip(
      message: context.tr('Add category'),
      child: OutlinedButton.icon(
        onPressed: _saving ? null : _newCategory,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        icon: const Icon(Icons.add, size: 20),
        label: Text(context.tr('Add category'), textAlign: TextAlign.center),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canAddCategory = context.watch<AuthProvider>().user?.isAdmin == true;
    final levels = {..._levelOptions, _level}.toList();
    final hasImage = _bytes != null || widget.course?.thumbnailUrl != null;
    final canSave =
        !_saving &&
        !_loadingCategories &&
        _categoryError == null &&
        _categories.isNotEmpty;

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? context.tr('Edit course') : context.tr('New course'),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      children: [
                        if (_bytes != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              _bytes!,
                              width: double.infinity,
                              height: 160,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                          CourseThumb(
                            category: _category ?? '',
                            url: widget.course?.thumbnailUrl,
                            width: double.infinity,
                            height: 160,
                            accent: widget.course == null
                                ? AppColors.muted
                                : AppColors.muted,
                          ),
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: FilledButton.tonalIcon(
                            onPressed: _saving ? null : _pickPhoto,
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: Text(
                              hasImage
                                  ? context.tr('Change photo')
                                  : context.tr('Add photo'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_error != null) ...[
                      ErrorBanner(_error!),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _titleCtrl,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: context.tr('Course title'),
                        hintText: context.tr('Enter the course title'),
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? context.tr('Enter a title')
                          : null,
                    ),
                    const SizedBox(height: 16),
                    if (!_loadingCategories &&
                        _categoryError == null &&
                        _categories.isEmpty)
                      _emptyCategories(canAdd: canAddCategory)
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_loadingCategories)
                                  const LinearProgressIndicator()
                                else if (_categoryError != null) ...[
                                  ErrorBanner(_categoryError!),
                                  TextButton(
                                    onPressed: _loadCategories,
                                    child: Text(context.tr('Retry categories')),
                                  ),
                                ] else
                                  AppDropdownField<String>(
                                    key: ValueKey(_category),
                                    initialValue: _category,
                                    decoration: InputDecoration(
                                      labelText: context.tr('Category'),
                                      prefixIcon: Icon(Icons.category_outlined),
                                    ),
                                    items: [
                                      for (final category in _categories)
                                        DropdownMenuItem(
                                          value: category.slug,
                                          child: Text(category.name),
                                        ),
                                    ],
                                    validator: (value) => value == null
                                        ? context.tr('Select a category')
                                        : null,
                                    onChanged: _saving
                                        ? null
                                        : (value) =>
                                              setState(() => _category = value),
                                  ),
                              ],
                            ),
                          ),
                          if (canAddCategory) ...[
                            const SizedBox(width: 8),
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: IconButton.filledTonal(
                                tooltip: context.tr('Add category'),
                                onPressed: _saving || _loadingCategories
                                    ? null
                                    : _newCategory,
                                icon: const Icon(Icons.add),
                              ),
                            ),
                          ],
                        ],
                      ),
                    const SizedBox(height: 16),
                    AppDropdownField<String>(
                      initialValue: _level,
                      decoration: InputDecoration(
                        labelText: context.tr('Level'),
                        prefixIcon: Icon(Icons.stairs_outlined),
                      ),
                      items: [
                        for (final l in levels)
                          DropdownMenuItem(
                            value: l,
                            child: Text(context.tr(l)),
                          ),
                      ],
                      onChanged: (v) => setState(() => _level = v ?? _level),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _feeCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: context.tr('Fee (USD)'),
                              hintText: context.tr('Enter fee'),
                              prefixIcon: Icon(Icons.attach_money),
                            ),
                            validator: (v) {
                              final n = double.tryParse((v ?? '').trim());
                              if (n == null) {
                                return context.tr('Enter a number');
                              }
                              if (n < 0 || n > 99999) {
                                return context.tr('0 to 99999');
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _durationCtrl,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: context.tr('Duration (months)'),
                              hintText: context.tr('Enter months'),
                              prefixIcon: Icon(Icons.schedule),
                            ),
                            validator: (v) {
                              final n = int.tryParse((v ?? '').trim());
                              if (n == null) {
                                return context.tr('Enter a number');
                              }
                              if (n < 1 || n > 60) return context.tr('1 to 60');
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descCtrl,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 5000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: context.tr('Description'),
                        hintText: context.tr('Enter a course description'),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: canSave ? _next : null,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(context.tr('Next')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
