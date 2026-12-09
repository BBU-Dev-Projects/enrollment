import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/role_style.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../services/user_manage_service.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gender_dropdown.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/profile_photo_field.dart';

class UserFormScreen extends StatefulWidget {
  /// null = create a new user, otherwise edit this user.
  final User? user;

  const UserFormScreen({super.key, this.user});

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final _service = UserManageService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _currentPassCtrl = TextEditingController();

  late String _role;
  String? _gender;
  late bool _isActive;
  bool _showPassword = false;
  bool _saving = false;
  XFile? _photo;
  bool _removePhoto = false;
  String? _error;

  bool get _isEdit => widget.user != null;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _nameCtrl = TextEditingController(text: u?.name ?? '');
    _emailCtrl = TextEditingController(text: u?.email ?? '');
    _phoneCtrl = TextEditingController(text: u?.phone ?? '');
    _role = u?.role ?? 'teacher';
    _gender = u?.gender;
    _isActive = u?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    _currentPassCtrl.dispose();
    super.dispose();
  }

  /// You cannot change your own role (the server refuses it too).
  bool get _roleLocked =>
      _isEdit &&
      (widget.user!.isAdmin ||
          context.read<AuthProvider>().user?.id == widget.user!.id);

  Future<void> _save() async {
    final tr = context.translations.tr;
    if (_saving || !_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final navigator = Navigator.of(context);
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final User saved;
      if (_isEdit) {
        saved = await _service.update(
          id: widget.user!.id,
          removeImage: _removePhoto,
          currentPassword: _currentPassCtrl.text,
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          role: _role,
          gender: _gender,
          isActive: _isActive,
          image: _photo,
          password: _passCtrl.text,
          passwordConfirmation: _confirmPassCtrl.text,
        );
      } else {
        saved = await _service.create(
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          password: _passCtrl.text,
          passwordConfirmation: _confirmPassCtrl.text,
          role: _role,
          gender: _gender,
          isActive: _isActive,
          image: _photo,
        );
      }

      await auth.applyUserUpdate(saved);
      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(
        AppToast(_isEdit ? tr('User updated.') : tr('User created.')),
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

  @override
  Widget build(BuildContext context) {
    final locked = _roleLocked;
    final isSelf =
        _isEdit && context.read<AuthProvider>().user?.id == widget.user!.id;

    return GradientScaffold(
      appBar: AppBar(
        title: Text(_isEdit ? context.tr('Edit user') : context.tr('New user')),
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
                    ProfilePhotoField(
                      name: _nameCtrl.text,
                      url: widget.user?.profileImageUrl,
                      role: _role,
                      gender: _gender,
                      enabled: !_saving,
                      onChanged: (image, remove) => setState(() {
                        _photo = image;
                        _removePhoto = remove;
                      }),
                    ),
                    const SizedBox(height: 24),

                    if (_error != null) ...[
                      ErrorBanner(_error!),
                      const SizedBox(height: 16),
                    ],
                    AppDropdownField<String>(
                      initialValue: _role,
                      decoration: InputDecoration(
                        labelText: context.tr('Role'),
                        prefixIcon: Icon(roleStyle(_role).icon),
                        helperText: locked
                            ? context.tr(
                                'This account’s role cannot be changed.',
                              )
                            : null,
                      ),
                      items: [
                        for (final role in const [
                          'student',
                          'teacher',
                          'admin',
                        ])
                          DropdownMenuItem(
                            value: role,
                            child: Text(context.tr(roleStyle(role).label)),
                          ),
                      ],
                      onChanged: locked || _saving
                          ? null
                          : (role) {
                              if (role != null) setState(() => _role = role);
                            },
                    ),
                    const SizedBox(height: 20),
                    Text(switch (_role) {
                      'admin' => context.tr(
                        'Full access. Admin role is protected.',
                      ),
                      'teacher' => context.tr(
                        'Manage classes, enrollments, and payments.',
                      ),
                      _ => context.tr('Enroll in courses and make payments.'),
                    }, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 20),
                    GenderDropdown(
                      value: _gender,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _gender = value),
                    ),
                    const SizedBox(height: 20),
                    AppDropdownField<bool>(
                      initialValue: _isActive,
                      decoration: InputDecoration(
                        labelText: context.tr('Account status'),
                        prefixIcon: Icon(
                          _isActive ? Icons.check_circle_outline : Icons.block,
                        ),
                        helperText: isSelf
                            ? context.tr(
                                'You cannot deactivate your own account.',
                              )
                            : null,
                        helperMaxLines: 3,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: true,
                          child: Text(context.tr('Active')),
                        ),
                        DropdownMenuItem(
                          value: false,
                          child: Text(context.tr('Inactive')),
                        ),
                      ],
                      onChanged: _saving || isSelf
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _isActive = value);
                              }
                            },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameCtrl,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: context.tr('Full name'),
                        hintText: context.tr('Enter your full name'),
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? context.tr('Enter a name')
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: context.tr('Email'),
                        hintText: context.tr('Enter an email'),
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                      validator: (v) {
                        final s = (v ?? '').trim();
                        if (s.isEmpty) return context.tr('Enter an email');
                        if (!s.contains('@') || !s.contains('.')) {
                          return context.tr('Enter a valid email');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      maxLength: 20,
                      decoration: InputDecoration(
                        labelText: context.tr('Phone (optional)'),
                        hintText: context.tr('Enter a phone number'),
                        prefixIcon: Icon(Icons.phone_outlined),
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_isEdit) ...[
                      TextFormField(
                        controller: _currentPassCtrl,
                        obscureText: !_showPassword,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: context.tr('Current password'),
                          hintText: context.tr('Enter the current password'),
                          prefixIcon: Icon(Icons.lock_outline),
                          helperText: context.tr(
                            'Required only for a password change.',
                          ),
                        ),
                        validator: (value) =>
                            _passCtrl.text.isNotEmpty && (value ?? '').isEmpty
                            ? context.tr('Enter the current password')
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: _isEdit
                            ? context.tr('New password')
                            : context.tr('Password'),
                        hintText: _isEdit
                            ? context.tr('Enter a new password')
                            : context.tr('Enter a password'),
                        helperText: _isEdit
                            ? context.tr(
                                'Leave blank to keep the current password.',
                              )
                            : context.tr('At least 6 characters'),
                        helperMaxLines: 2,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                      validator: (v) {
                        final s = v ?? '';
                        if (_isEdit && s.isEmpty) return null;
                        if (s.length < 6) {
                          return context.tr('Use at least 6 characters');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirmPassCtrl,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _saving ? null : _save(),
                      decoration: InputDecoration(
                        labelText: _isEdit
                            ? context.tr('Confirm new password')
                            : context.tr('Confirm password'),
                        hintText: _isEdit
                            ? context.tr('Re-enter the new password')
                            : context.tr('Re-enter the password'),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _showPassword
                              ? context.tr('Hide password')
                              : context.tr('Show password'),
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                      validator: (value) {
                        if (_isEdit &&
                            _passCtrl.text.isEmpty &&
                            (value ?? '').isEmpty) {
                          return null;
                        }
                        if ((value ?? '').isEmpty) {
                          return context.tr('Confirm the password');
                        }
                        return value != _passCtrl.text
                            ? context.tr('Passwords do not match')
                            : null;
                      },
                    ),
                    const SizedBox(height: 24),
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
                                  : context.tr('Create'),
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
