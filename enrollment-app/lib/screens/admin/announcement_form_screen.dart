import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/announcement.dart';
import '../../models/managed_announcement.dart';
import '../../services/announcement_manage_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/switch_card.dart';
import '../student/announcement_detail_screen.dart';

class AnnouncementFormScreen extends StatefulWidget {
  /// null = create a new announcement, otherwise edit this one.
  final ManagedAnnouncement? item;

  const AnnouncementFormScreen({super.key, this.item});

  @override
  State<AnnouncementFormScreen> createState() => _AnnouncementFormScreenState();
}

class _AnnouncementFormScreenState extends State<AnnouncementFormScreen> {
  static const _maxImageBytes = 5 * 1024 * 1024; // matches the server's 5 MB

  final _service = AnnouncementManageService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;

  late bool _isActive;
  XFile? _picked;
  Uint8List? _pickedBytes;

  String? _error;
  bool _saving = false;
  bool _removeImage = false;
  bool _imageHover = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final a = widget.item;
    _titleCtrl = TextEditingController(text: a?.title ?? '');
    _contentCtrl = TextEditingController(text: a?.content ?? '');
    _isActive = a?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final tr = context.translations.tr;
    try {
      await _chooseImage();
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = tr('Could not open the image picker. Please try again.'),
        );
      }
    }
  }

  Future<void> _chooseImage() async {
    final tr = context.translations.tr;
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;

    final bytes = await file.readAsBytes();
    if (!mounted) return;

    if (bytes.length > _maxImageBytes) {
      setState(
        () =>
            _error = tr('That image is larger than 5 MB. Pick a smaller one.'),
      );
      return;
    }

    setState(() {
      _error = null;
      _picked = file;
      _pickedBytes = bytes;
      _removeImage = false;
    });
  }

  Future<void> _save() async {
    final tr = context.translations.tr;
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await _service.save(
        id: widget.item?.id,
        title: _titleCtrl.text.trim(),
        content: _contentCtrl.text.trim(),
        isActive: _isActive,
        image: _picked,
        removeImage: _removeImage,
      );

      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(
        AppToast(
          _isEdit ? tr('Announcement updated.') : tr('Announcement created.'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = tr('Something went wrong. Please try again.');
      });
    }
  }

  Widget _imageArea() {
    final existing = _removeImage ? null : widget.item?.imageUrl;
    final hasImage = _pickedBytes != null || existing != null;

    final placeholder = Container(
      color: Colors.transparent,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.selected,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.add_photo_alternate_outlined,
                size: 28,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              context.tr('Add an image (optional)'),
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 2),
            Text(
              context.tr('Click to choose a photo'),
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );

    final Widget content;
    if (_pickedBytes != null) {
      content = Image.memory(_pickedBytes!, fit: BoxFit.cover);
    } else if (existing != null) {
      content = Image.network(
        existing,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else {
      content = placeholder;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MouseRegion(
          cursor: _saving ? SystemMouseCursors.basic : SystemMouseCursors.click,
          onEnter: (_) => setState(() => _imageHover = true),
          onExit: (_) => setState(() => _imageHover = false),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              height: 180,
              decoration: BoxDecoration(
                color: _imageHover ? AppColors.selected : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _imageHover ? AppColors.ink : AppColors.line,
                  width: _imageHover ? 1.5 : 1,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _saving ? null : _pickImage,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      content,
                      if (_imageHover && hasImage)
                        Container(
                          color: Colors.black.withValues(alpha: 0.52),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.photo_camera_outlined,
                                color: Colors.white,
                                size: 30,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                context.tr('Change image'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _saving ? null : _pickImage,
            icon: const Icon(Icons.image_outlined),
            label: Text(
              (_pickedBytes != null || existing != null)
                  ? context.tr('Change image')
                  : context.tr('Choose image'),
            ),
          ),
        ),
        if (_pickedBytes != null || existing != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _saving
                  ? null
                  : () => setState(() {
                      _picked = null;
                      _pickedBytes = null;
                      _removeImage = true;
                    }),
              icon: const Icon(Icons.delete_outline),
              label: Text(context.tr('Remove image')),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          _isEdit
              ? context.tr('Edit announcement')
              : context.tr('New announcement'),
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
                    if (_error != null) ...[
                      ErrorBanner(_error!),
                      const SizedBox(height: 16),
                    ],
                    _imageArea(),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _titleCtrl,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 200,
                      decoration: InputDecoration(
                        labelText: context.tr('Title'),
                        hintText: context.tr('Enter the announcement title'),
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? context.tr('Enter a title')
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _contentCtrl,
                      minLines: 5,
                      maxLines: 10,
                      maxLength: 10000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: context.tr('Message'),
                        hintText: context.tr('Enter your announcement'),
                        alignLabelWithHint: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? context.tr('Enter the message')
                          : null,
                    ),
                    const SizedBox(height: 8),
                    SwitchCard(
                      label: _isActive
                          ? context.tr('Public · Visible to students')
                          : context.tr('Hidden · Teachers and admins only'),
                      value: _isActive,
                      onChanged: _saving
                          ? null
                          : (v) => setState(() => _isActive = v),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AnnouncementDetailScreen(
                                  announcement: Announcement(
                                    id: widget.item?.id ?? 0,
                                    title: _titleCtrl.text.trim().isEmpty
                                        ? context.tr('Untitled announcement')
                                        : _titleCtrl.text.trim(),
                                    content: _contentCtrl.text.trim(),
                                    imageUrl: _removeImage
                                        ? null
                                        : widget.item?.imageUrl,
                                    createdAt: widget.item?.createdAt,
                                  ),
                                  preview: true,
                                  previewImage: _pickedBytes,
                                ),
                              ),
                            ),
                      icon: const Icon(Icons.visibility_outlined),
                      label: Text(context.tr('Preview')),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onInk,
                              ),
                            )
                          : Text(
                              _isEdit
                                  ? context.tr('Save')
                                  : _isActive
                                  ? context.tr('Publish')
                                  : context.tr('Save hidden'),
                            ),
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
