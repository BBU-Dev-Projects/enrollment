import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api_exception.dart';
import '../../models/school_resource.dart';
import '../../services/school_resource_service.dart';
import '../../widgets/auth_field.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/switch_card.dart';
import '../../widgets/profile_photo_field.dart';

class SchoolResourceFormScreen extends StatefulWidget {
  final SchoolResourceKind kind;
  final SchoolResource? resource;

  const SchoolResourceFormScreen({
    super.key,
    required this.kind,
    this.resource,
  });

  @override
  State<SchoolResourceFormScreen> createState() =>
      _SchoolResourceFormScreenState();
}

class _SchoolResourceFormScreenState extends State<SchoolResourceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = SchoolResourceService();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _capacity;
  late final TextEditingController _location;
  late bool _active;
  bool _saving = false;
  XFile? _photo;
  bool _removePhoto = false;
  String? _error;
  bool get _teacher => widget.kind == SchoolResourceKind.teacher;

  @override
  void initState() {
    super.initState();
    final item = widget.resource;
    _name = TextEditingController(text: item?.name ?? '');
    _email = TextEditingController(text: item?.email ?? '');
    _phone = TextEditingController(text: item?.phone ?? '');
    _capacity = TextEditingController(text: '${item?.capacity ?? 30}');
    _location = TextEditingController(text: item?.location ?? '');
    _active = item?.isActive ?? true;
  }

  @override
  void dispose() {
    for (final controller in [_name, _email, _phone, _capacity, _location]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await _service.save(
        widget.kind,
        {
          'name': _name.text.trim(),
          'is_active': _active,
          if (_teacher) ...{
            'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
            'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
          } else ...{
            'capacity': int.parse(_capacity.text.trim()),
            'location': _location.text.trim().isEmpty
                ? null
                : _location.text.trim(),
          },
        },
        id: widget.resource?.id,
        image: _photo,
        removeImage: _removePhoto,
      );
      if (!mounted) return;
      navigator.pop(saved);
      messenger.showSnackBar(
        AppToast(
          '${widget.kind.label} ${widget.resource == null ? 'created' : 'updated'}.',
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _saving = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not save. Please try again.';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => GradientScaffold(
    appBar: AppBar(
      title: Text(
        '${widget.resource == null ? 'New' : 'Edit'} ${widget.kind.label.toLowerCase()}',
      ),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_teacher) ...[
                    ProfilePhotoField(
                      name: _name.text,
                      url: widget.resource?.profileImageUrl,
                      enabled: !_saving,
                      onChanged: (image, remove) => setState(() {
                        _photo = image;
                        _removePhoto = remove;
                      }),
                    ),
                    const SizedBox(height: 24),
                  ],
                  if (_error != null) ...[
                    ErrorBanner(_error!),
                    const SizedBox(height: 20),
                  ],
                  AuthField(
                    label: _teacher ? 'Full name' : 'Room name',
                    child: TextFormField(
                      controller: _name,
                      onChanged: (_) => setState(() {}),
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: _teacher
                            ? 'Enter the teacher’s name'
                            : 'Enter a room name (e.g. A101)',
                      ),
                      maxLength: _teacher ? 100 : 20,
                      validator: (value) => value?.trim().isNotEmpty == true
                          ? null
                          : 'Enter a name',
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_teacher) ...[
                    AuthField(
                      label: 'Email (optional)',
                      child: TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          counterText: '',
                          hintText: 'Enter your Gmail address',
                        ),
                        maxLength: 150,
                        validator: (value) =>
                            value!.trim().isEmpty ||
                                RegExp(
                                  r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                ).hasMatch(value.trim())
                            ? null
                            : 'Enter a valid email',
                      ),
                    ),
                    const SizedBox(height: 16),
                    AuthField(
                      label: 'Phone (optional)',
                      child: TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        maxLength: 20,
                        decoration: const InputDecoration(
                          counterText: '',
                          hintText: 'Enter a phone number',
                        ),
                      ),
                    ),
                  ] else ...[
                    AuthField(
                      label: 'Room capacity',
                      child: TextFormField(
                        controller: _capacity,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          counterText: '',
                          hintText: 'Enter number of seats',
                        ),
                        validator: (value) {
                          final count = int.tryParse(value?.trim() ?? '');
                          return count == null || count < 1 || count > 500
                              ? 'Enter 1 to 500 seats'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    AuthField(
                      label: 'Location (optional)',
                      child: TextFormField(
                        controller: _location,
                        maxLength: 150,
                        decoration: const InputDecoration(
                          counterText: '',
                          hintText: 'Enter the building or floor',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SwitchCard(
                    label: 'Active',
                    value: _active,
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _active = v),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save'),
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
