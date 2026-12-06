import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';
import 'photo_crop_dialog.dart';
import 'user_avatar.dart';

class ProfilePhotoField extends StatefulWidget {
  final String name;
  final String? url;
  final String role;
  final String? gender;
  final bool enabled;
  final void Function(XFile? image, bool remove) onChanged;

  const ProfilePhotoField({
    super.key,
    required this.name,
    this.url,
    this.role = 'student',
    this.gender,
    this.enabled = true,
    required this.onChanged,
  });

  @override
  State<ProfilePhotoField> createState() => _ProfilePhotoFieldState();
}

class _ProfilePhotoFieldState extends State<ProfilePhotoField> {
  Uint8List? _bytes;
  bool _removed = false;
  bool _picking = false;
  bool _hovered = false;
  bool _focused = false;
  String? _error;

  Future<void> _pick() async {
    final tr = context.translations.tr;
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 5 * 1024 * 1024) {
        setState(() => _error = tr('Choose a photo under 5 MB.'));
        return;
      }

      final cropped = await showPhotoCropDialog(context, bytes);
      if (cropped == null || !mounted) return;

      final croppedFile = XFile.fromData(
        cropped,
        name: 'profile.png',
        mimeType: 'image/png',
      );
      setState(() {
        _bytes = cropped;
        _removed = false;
        _error = null;
      });
      widget.onChanged(croppedFile, false);
    } catch (_) {
      if (mounted) setState(() => _error = tr('Could not open photos.'));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        _bytes != null || (!_removed && widget.url?.trim().isNotEmpty == true);
    final canEdit = widget.enabled && !_picking;
    final label = hasPhoto
        ? context.tr('Change photo')
        : context.tr('Add photo');
    final showOverlay = widget.enabled && (_hovered || _focused || _picking);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Center(
          child: Semantics(
            label: label,
            button: true,
            enabled: canEdit,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: canEdit ? _pick : null,
                onHover: (hovered) => setState(() => _hovered = hovered),
                onFocusChange: (focused) => setState(() => _focused = focused),
                child: SizedBox(
                  width: 104,
                  height: 104,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _focused ? AppColors.ink : AppColors.line,
                            width: _focused ? 2 : 1,
                          ),
                        ),
                        child: UserAvatar(
                          name: widget.name,
                          url: _removed ? null : widget.url,
                          bytes: _bytes,
                          role: widget.role,
                          gender: widget.gender,
                          radius: 48,
                        ),
                      ),
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: ClipOval(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 150),
                              child: showOverlay
                                  ? Container(
                                      key: const ValueKey('photo-edit-overlay'),
                                      color: AppColors.ink.withValues(
                                        alpha: 0.72,
                                      ),
                                      alignment: Alignment.center,
                                      child: _picking
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Padding(
                                              padding: const EdgeInsets.all(8),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.photo_camera_outlined,
                                                    color: Colors.white,
                                                    size: 20,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    label,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                    )
                                  : const SizedBox.expand(
                                      key: ValueKey('photo-idle'),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      if (widget.enabled)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AppColors.ink,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.edit_outlined,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (hasPhoto)
          TextButton(
            onPressed: canEdit
                ? () {
                    setState(() {
                      _bytes = null;
                      _removed = true;
                      _error = null;
                    });
                    widget.onChanged(null, true);
                  }
                : null,
            child: Text(context.tr('Remove photo')),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.error),
            ),
          ),
      ],
    );
  }
}
