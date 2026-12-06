import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Round profile picture. Shows (in order): a just-picked photo, the saved
/// photo from the server, or a default avatar for the person's role and gender.
class UserAvatar extends StatelessWidget {
  static const defaultAsset = 'assets/images/avatars/student_neutral.png';

  final String name;
  final String? url;
  final Uint8List? bytes;
  final String? role; // student | teacher | admin
  final String? gender; // male | female | null
  final double radius;

  const UserAvatar({
    super.key,
    required this.name,
    this.url,
    this.bytes,
    this.role,
    this.gender,
    this.radius = 40,
  });

  /// The bundled default image for a role and gender. Unknown values fall back
  /// to the student neutral image, so a missing field never breaks the avatar.
  static String assetFor(String? role, String? gender) {
    final safeRole = switch (role) {
      'teacher' || 'admin' => role!,
      _ => 'student',
    };
    final safeGender = gender == 'male' || gender == 'female'
        ? gender!
        : 'neutral';
    return 'assets/images/avatars/${safeRole}_$safeGender.png';
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();

    final words = trimmed
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final letters = words.isEmpty
        ? '?'
        : [
            words.first,
            if (words.length > 1) words.last,
          ].map((word) => word.characters.first.toUpperCase()).join();

    final initials = Container(
      color: AppColors.selected,
      alignment: Alignment.center,
      child: Text(
        letters,
        style: TextStyle(
          fontSize: radius * 0.65,
          fontWeight: FontWeight.bold,
          color: AppColors.muted,
        ),
      ),
    );

    Widget defaultAvatar() => Image.asset(
      assetFor(role, gender),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => initials,
    );

    Widget child = defaultAvatar();
    if (bytes != null) {
      child = Image.memory(
        bytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => defaultAvatar(),
      );
    } else if (url?.trim().isNotEmpty == true) {
      child = Image.network(
        url!,
        fit: BoxFit.cover,
        // On Flutter web, falls back to a plain <img> when CORS blocks the image.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (context, error, stack) => defaultAvatar(),
      );
    }

    return ClipOval(
      child: SizedBox(width: radius * 2, height: radius * 2, child: child),
    );
  }
}
