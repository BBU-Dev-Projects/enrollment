import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/course.dart';
import '../../models/course_lesson.dart';
import '../../services/course_content_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/course_outline.dart' show materialIcon;
import '../../widgets/dialog_actions.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/form_section_heading.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/switch_card.dart';
import 'manage_schedules_screen.dart';

/// What students get for their fee: outcomes, preview, certificate, and the
/// lesson outline with files and links that unlock after approval.
class CourseContentScreen extends StatefulWidget {
  final Course course;
  final bool courseSetup;

  const CourseContentScreen({
    super.key,
    required this.course,
    this.courseSetup = false,
  });

  @override
  State<CourseContentScreen> createState() => _CourseContentScreenState();
}

class _CourseContentScreenState extends State<CourseContentScreen> {
  static const _fileTypes = [
    'pdf',
    'doc',
    'docx',
    'ppt',
    'pptx',
    'xls',
    'xlsx',
    'txt',
    'zip',
    'jpg',
    'jpeg',
    'png',
    'mp4',
  ];
  static const _maxFileBytes = 50 * 1024 * 1024;
  static const _maxOutcomes = 12;

  final _service = CourseContentService();
  final _detailsKey = GlobalKey<FormState>();
  late final TextEditingController _outcomesCtrl;
  late final TextEditingController _includedCtrl;
  late final TextEditingController _videoCtrl;
  late bool _certificate;
  bool _savingDetails = false;

  List<CourseLesson>? _lessons;
  String? _error;
  bool _loading = true;
  bool _working = false;
  late Course _savedCourse;

  @override
  void initState() {
    super.initState();
    final course = widget.course;
    _savedCourse = course;
    _outcomesCtrl = TextEditingController(
      text: course.learningOutcomes.join('\n'),
    );
    _includedCtrl = TextEditingController(
      text: course.includedItems.join('\n'),
    );
    _videoCtrl = TextEditingController(text: course.previewVideoUrl ?? '');
    _certificate = course.hasCertificate;
    _load();
  }

  @override
  void dispose() {
    _outcomesCtrl.dispose();
    _includedCtrl.dispose();
    _videoCtrl.dispose();
    super.dispose();
  }

  String _message(Object error) => error is ApiException
      ? error.message
      : context.tr('Something went wrong. Please try again.');

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lessons = await _service.fetchLessons(widget.course.id);
      if (!mounted) return;
      setState(() {
        _lessons = lessons;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _message(e);
        _loading = false;
      });
    }
  }

  /// Runs a change, shows its result, and reloads the outline.
  Future<void> _run(Future<void> Function() action, String success) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _working = true);
    try {
      await action();
      await _load();
      messenger.showSnackBar(AppToast(success));
    } catch (e) {
      messenger.showSnackBar(AppToast(_message(e), isError: true));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  List<String> get _outcomes => _outcomesCtrl.text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  List<String> get _includedItems => _includedCtrl.text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  bool get _detailsChanged =>
      !listEquals(_outcomes, _savedCourse.learningOutcomes) ||
      !listEquals(_includedItems, _savedCourse.includedItems) ||
      _videoCtrl.text.trim() != (_savedCourse.previewVideoUrl ?? '') ||
      _certificate != _savedCourse.hasCertificate;

  Future<void> _continueSetup() async {
    if (_working || _savingDetails) return;
    if (_detailsChanged && !await _saveDetails()) return;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ManageSchedulesScreen(
          course: _savedCourse,
          setUpFirstClass: true,
          courseSetup: true,
        ),
      ),
    );
  }

  Future<bool> _saveDetails() async {
    final tr = context.translations.tr;
    if (_savingDetails) return false;
    if (!_detailsKey.currentState!.validate()) {
      await Scrollable.ensureVisible(_detailsKey.currentContext!);
      return false;
    }
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _savingDetails = true);
    try {
      final video = _videoCtrl.text.trim();
      _savedCourse = await _service.saveLearningDetails(
        widget.course.id,
        outcomes: _outcomes,
        includedItems: _includedItems,
        previewVideoUrl: video.isEmpty ? null : video,
        hasCertificate: _certificate,
      );
      messenger.showSnackBar(AppToast(tr('Course details saved.')));
      return true;
    } catch (e) {
      messenger.showSnackBar(AppToast(_message(e), isError: true));
      return false;
    } finally {
      if (mounted) setState(() => _savingDetails = false);
    }
  }

  // ---- Lessons ----

  Future<void> _editLesson([CourseLesson? lesson]) async {
    final tr = context.translations.tr;
    final values = await _showFieldsDialog(
      title: lesson == null ? tr('Add lesson') : tr('Edit lesson'),
      confirmLabel: lesson == null ? tr('Add') : tr('Save'),
      fields: [
        _Field(
          label: tr('Lesson title'),
          hint: tr('Enter a lesson title'),
          initial: lesson?.title,
          maxLength: 150,
          required: true,
        ),
        _Field(
          label: tr('Summary (optional)'),
          hint: tr('Enter a lesson summary'),
          initial: lesson?.summary,
          maxLength: 2000,
          maxLines: 3,
        ),
      ],
    );
    if (values == null) return;
    await _run(
      () => _service.saveLesson(
        courseId: widget.course.id,
        lessonId: lesson?.id,
        title: values[0],
        summary: values[1].isEmpty ? null : values[1],
      ),
      lesson == null ? tr('Lesson added.') : tr('Lesson updated.'),
    );
  }

  Future<void> _deleteLesson(CourseLesson lesson) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Delete lesson?'),
      message: tr('Its files and links will be removed for every student.'),
      confirmLabel: tr('Delete'),
      cancelLabel: tr('Cancel'),
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    await _run(() => _service.deleteLesson(lesson.id), tr('Lesson deleted.'));
  }

  Future<void> _move(int index, int delta) async {
    final lessons = [...?_lessons];
    final target = index + delta;
    if (target < 0 || target >= lessons.length) return;
    final lesson = lessons.removeAt(index);
    lessons.insert(target, lesson);
    setState(() => _lessons = lessons); // move immediately, then confirm
    await _run(
      () =>
          _service.reorder(widget.course.id, lessons.map((l) => l.id).toList()),
      context.tr('Lesson order saved.'),
    );
  }

  // ---- Materials ----

  Future<void> _addLink(CourseLesson lesson) async {
    final tr = context.translations.tr;
    final values = await _showFieldsDialog(
      title: tr('Add video or link'),
      confirmLabel: tr('Add'),
      fields: [
        _Field(
          label: tr('Title'),
          hint: tr('Enter a material title'),
          maxLength: 150,
          required: true,
        ),
        _Field(
          label: tr('Link'),
          hint: tr('Enter a link'),
          maxLength: 2048,
          keyboardType: TextInputType.url,
          required: true,
          validator: _validateUrl,
        ),
      ],
    );
    if (values == null) return;
    await _run(
      () => _service.addLink(
        lessonId: lesson.id,
        title: values[0],
        url: values[1],
      ),
      tr('Material added.'),
    );
  }

  Future<void> _addFile(CourseLesson lesson) async {
    final tr = context.translations.tr;
    final messenger = ScaffoldMessenger.of(context);
    final PlatformFile? file;
    final int? length;
    try {
      file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: _fileTypes,
      );
      if (file == null || !mounted) return;
      // Check the size before reading so a huge file is never loaded.
      length = await file.length();
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          AppToast(tr('Could not open the file picker.'), isError: true),
        );
      }
      return;
    }
    if (!mounted) return;
    final fileName = file.name;
    if (length != null && length > _maxFileBytes) {
      messenger.showSnackBar(
        AppToast(tr('Files can be up to 50 MB.'), isError: true),
      );
      return;
    }
    final List<int> bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      messenger.showSnackBar(
        AppToast(tr('Could not read this file.'), isError: true),
      );
      return;
    }
    if (bytes.length > _maxFileBytes) {
      messenger.showSnackBar(
        AppToast(tr('Files can be up to 50 MB.'), isError: true),
      );
      return;
    }
    if (!mounted) return;
    final dot = fileName.lastIndexOf('.');
    final values = await _showFieldsDialog(
      title: tr('Add file'),
      confirmLabel: tr('Upload'),
      fields: [
        _Field(
          label: tr('Title'),
          hint: tr('Enter a file title'),
          initial: dot > 0 ? fileName.substring(0, dot) : fileName,
          maxLength: 150,
          required: true,
        ),
      ],
      note: fileName,
    );
    if (values == null) return;
    await _run(
      () => _service.addFile(
        lessonId: lesson.id,
        title: values[0],
        bytes: bytes,
        fileName: fileName,
      ),
      tr('Material added.'),
    );
  }

  Future<void> _deleteMaterial(LessonMaterial material) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Remove material?'),
      message: material.title,
      confirmLabel: tr('Remove'),
      cancelLabel: tr('Cancel'),
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    await _run(
      () => _service.deleteMaterial(material.id),
      tr('Material removed.'),
    );
  }

  String? _validateUrl(String value) {
    final uri = Uri.tryParse(value);
    final ok =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    return ok ? null : context.tr('Enter a link starting with https://');
  }

  Future<List<String>?> _showFieldsDialog({
    required String title,
    required String confirmLabel,
    required List<_Field> fields,
    String? note,
  }) => showDialog<List<String>>(
    context: context,
    builder: (_) => _FieldsDialog(
      title: title,
      confirmLabel: confirmLabel,
      fields: fields,
      note: note,
    ),
  );

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lessons = _lessons ?? const <CourseLesson>[];

    return GradientScaffold(
      appBar: AppBar(
        title: Text(context.tr('Course content')),
        bottom: _working
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.course.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _outlineHeader(context),
                      if (_loading && _lessons == null)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_error != null) ...[
                        ErrorBanner(_error!),
                        TextButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: Text(context.tr('Try again')),
                        ),
                      ] else if (lessons.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            context.tr('No lessons yet'),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        )
                      else
                        for (final (index, lesson) in lessons.indexed)
                          _lessonCard(context, index, lesson, lessons.length),
                      const SizedBox(height: 28),
                      _details(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _details(BuildContext context) => Form(
    key: _detailsKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormSectionHeading(title: context.tr('What students get')),
        TextFormField(
          controller: _includedCtrl,
          enabled: !_savingDetails,
          minLines: 2,
          maxLines: 6,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(
            labelText: context.tr("What's included"),
            hintText: context.tr('Enter included items'),
            helperText: context.tr('One per line · max 12'),
            helperMaxLines: 3,
            alignLabelWithHint: true,
          ),
          validator: (_) {
            final items = _includedItems;
            if (items.length > 12) return context.tr('Use up to 12 items.');
            if (items.any((item) => item.length > 200)) {
              return context.tr('Keep each item under 200 characters.');
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _outcomesCtrl,
          minLines: 3,
          maxLines: 8,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(
            labelText: context.tr("What you'll learn"),
            hintText: context.tr('Enter learning outcomes'),
            helperText: context.tr('One per line · max 12'),
            alignLabelWithHint: true,
          ),
          validator: (_) {
            final outcomes = _outcomes;
            if (outcomes.length > _maxOutcomes) {
              return context.tr('Use up to 12 points.');
            }
            if (outcomes.any((line) => line.length > 200)) {
              return context.tr('Keep each point under 200 characters.');
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _videoCtrl,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: context.tr('Preview video (optional)'),
            hintText: context.tr('Enter a video link'),
          ),
          validator: (value) {
            final text = value?.trim() ?? '';
            return text.isEmpty ? null : _validateUrl(text);
          },
        ),
        const SizedBox(height: 16),
        SwitchCard(
          label: context.tr('Certificate of completion'),
          value: _certificate,
          onChanged: _savingDetails
              ? null
              : (value) => setState(() => _certificate = value),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _savingDetails ? null : _saveDetails,
          child: _savingDetails
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(context.tr('Save details')),
        ),
        if (widget.courseSetup) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _working || _savingDetails ? null : _continueSetup,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(
              context.tr('Next: class schedule'),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    ),
  );

  Widget _outlineHeader(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            context.tr('Course outline'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 12),
        FilledButton.icon(
          key: const ValueKey('add-lesson'),
          style: FilledButton.styleFrom(
            shape: const RoundedRectangleBorder(),
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            visualDensity: VisualDensity.compact,
          ),
          onPressed: _working ? null : () => _editLesson(),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(context.tr('Lesson')),
        ),
      ],
    ),
  );

  Widget _lessonCard(
    BuildContext context,
    int index,
    CourseLesson lesson,
    int count,
  ) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (lesson.summary != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        lesson.summary!,
                        maxLines: 3,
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
              PopupMenuButton<String>(
                tooltip: context.tr('Lesson actions'),
                enabled: !_working,
                onSelected: (value) => switch (value) {
                  'edit' => _editLesson(lesson),
                  'up' => _move(index, -1),
                  'down' => _move(index, 1),
                  _ => _deleteLesson(lesson),
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text(context.tr('Edit'))),
                  if (index > 0)
                    PopupMenuItem(
                      value: 'up',
                      child: Text(context.tr('Move up')),
                    ),
                  if (index < count - 1)
                    PopupMenuItem(
                      value: 'down',
                      child: Text(context.tr('Move down')),
                    ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      context.tr('Delete'),
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
          for (final material in lesson.materials)
            Padding(
              padding: const EdgeInsets.only(left: 44, top: 8, right: 8),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 4, 0, 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(materialIcon(material), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            material.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (material.detail.isNotEmpty)
                            Text(
                              material.detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Remove'),
                      onPressed: _working
                          ? null
                          : () => _deleteMaterial(material),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 36, top: 6),
            child: Wrap(
              spacing: 4,
              children: [
                TextButton.icon(
                  onPressed: _working ? null : () => _addFile(lesson),
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: Text(context.tr('Add file')),
                ),
                TextButton.icon(
                  onPressed: _working ? null : () => _addLink(lesson),
                  icon: const Icon(Icons.add_link_rounded, size: 18),
                  label: Text(context.tr('Add video or link')),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Field {
  final String label;
  final String? hint;
  final String? initial;
  final int maxLength;
  final int maxLines;
  final bool required;
  final TextInputType? keyboardType;
  final String? Function(String value)? validator;

  const _Field({
    required this.label,
    this.hint,
    this.initial,
    required this.maxLength,
    this.maxLines = 1,
    this.required = false,
    this.keyboardType,
    this.validator,
  });
}

class _FieldsDialog extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final List<_Field> fields;
  final String? note;

  const _FieldsDialog({
    required this.title,
    required this.confirmLabel,
    required this.fields,
    this.note,
  });

  @override
  State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final List<TextEditingController> _controllers = [
    for (final field in widget.fields)
      TextEditingController(text: field.initial ?? ''),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop([for (final c in _controllers) c.text.trim()]);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    scrollable: true,
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.note != null) ...[
            Row(
              children: [
                const Icon(
                  Icons.attach_file_rounded,
                  size: 16,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.note!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          for (final (index, field) in widget.fields.indexed) ...[
            if (index > 0) const SizedBox(height: 12),
            TextFormField(
              controller: _controllers[index],
              autofocus: index == 0,
              maxLength: field.maxLength,
              maxLines: field.maxLines,
              minLines: 1,
              keyboardType: field.keyboardType,
              textInputAction: field.maxLines > 1
                  ? TextInputAction.newline
                  : (index == widget.fields.length - 1
                        ? TextInputAction.done
                        : TextInputAction.next),
              onFieldSubmitted: index == widget.fields.length - 1
                  ? (_) => _submit()
                  : null,
              decoration: InputDecoration(
                labelText: field.label,
                hintText: field.hint,
                counterText: '',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) {
                  return field.required
                      ? context.tr('This field is required')
                      : null;
                }
                return field.validator?.call(text);
              },
            ),
          ],
        ],
      ),
    ),
    actions: [
      DialogActions(
        onCancel: () => Navigator.of(context).pop(),
        onConfirm: _submit,
        confirmLabel: widget.confirmLabel,
      ),
    ],
  );
}
